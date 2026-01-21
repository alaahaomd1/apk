import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
import 'package:file_picker/file_picker.dart';
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:intl/intl.dart';


// 1. تعريف نماذج البيانات
class User {
  String name;
  List<Subject> subjects;
  bool notificationsEnabled;
  bool studyModeRestricted;
  ThemeMode preferredTheme;
  bool deepSeekEnabled;
  bool localAIEnabled;
  int focusPenaltyMinutes;
  int notificationInterval;

  User({
    required this.name,
    required this.subjects,
    this.notificationsEnabled = true,
    this.studyModeRestricted = false,
    this.preferredTheme = ThemeMode.system,
    this.deepSeekEnabled = true,
    this.localAIEnabled = false,
    this.focusPenaltyMinutes = 30,
    this.notificationInterval = 60,
  });

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'subjects': subjects.map((s) => s.toJson()).toList(),
      'notificationsEnabled': notificationsEnabled,
      'studyModeRestricted': studyModeRestricted,
      'preferredTheme': preferredTheme.index,
      'deepSeekEnabled': deepSeekEnabled,
      'localAIEnabled': localAIEnabled,
      'focusPenaltyMinutes': focusPenaltyMinutes,
      'notificationInterval': notificationInterval,
    };
  }

  static User fromJson(Map<String, dynamic> json) {
    return User(
      name: json['name'] ?? 'مستخدم',
      subjects: (json['subjects'] as List? ?? [])
          .map((s) => Subject.fromJson(s))
          .toList(),
      notificationsEnabled: json['notificationsEnabled'] ?? true,
      studyModeRestricted: json['studyModeRestricted'] ?? false,
      preferredTheme: ThemeMode.values[json['preferredTheme'] ?? 0],
      deepSeekEnabled: json['deepSeekEnabled'] ?? true,
      localAIEnabled: json['localAIEnabled'] ?? false,
      focusPenaltyMinutes: json['focusPenaltyMinutes'] ?? 30,
      notificationInterval: json['notificationInterval'] ?? 60,
    );
  }
}

class Subject {
  String name;
  String type;
  Color color;
  double progress;
  List<String> topics;
  List<String> files;

  Subject({
    required this.name,
    required this.type,
    required this.color,
    this.progress = 0.0,
    required this.topics,
    this.files = const [],
  });

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'type': type,
      'color': color.value,
      'progress': progress,
      'topics': topics,
      'files': files,
    };
  }

  static Subject fromJson(Map<String, dynamic> json) {
    return Subject(
      name: json['name'] ?? 'مادة',
      type: json['type'] ?? 'نظري',
      color: Color(json['color'] ?? Colors.blue.value),
      progress: json['progress'] ?? 0.0,
      topics: List<String>.from(json['topics'] ?? []),
      files: List<String>.from(json['files'] ?? []),
    );
  }
}

class StudyPlan {
  String title;
  DateTime startDate;
  DateTime endDate;
  List<StudySession> sessions;
  double progress;

  StudyPlan({
    required this.title,
    required this.startDate,
    required this.endDate,
    required this.sessions,
    this.progress = 0.0,
  });

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'startDate': startDate.toIso8601String(),
      'endDate': endDate.toIso8601String(),
      'sessions': sessions.map((s) => s.toJson()).toList(),
      'progress': progress,
    };
  }

  static StudyPlan fromJson(Map<String, dynamic> json) {
    return StudyPlan(
      title: json['title'] ?? 'خطة دراسية',
      startDate: DateTime.parse(json['startDate'] ?? DateTime.now().toIso8601String()),
      endDate: DateTime.parse(json['endDate'] ?? DateTime.now().add(Duration(days: 30)).toIso8601String()),
      sessions: (json['sessions'] as List? ?? [])
          .map((s) => StudySession.fromJson(s))
          .toList(),
      progress: json['progress'] ?? 0.0,
    );
  }
}

class StudySession {
  String subjectName;
  DateTime date;
  int duration;
  String topic;
  bool completed;

  StudySession({
    required this.subjectName,
    required this.date,
    required this.duration,
    required this.topic,
    this.completed = false,
  });

  Map<String, dynamic> toJson() {
    return {
      'subjectName': subjectName,
      'date': date.toIso8601String(),
      'duration': duration,
      'topic': topic,
      'completed': completed,
    };
  }

  static StudySession fromJson(Map<String, dynamic> json) {
    return StudySession(
      subjectName: json['subjectName'] ?? 'مادة',
      date: DateTime.parse(json['date'] ?? DateTime.now().toIso8601String()),
      duration: json['duration'] ?? 60,
      topic: json['topic'] ?? 'موضوع',
      completed: json['completed'] ?? false,
    );
  }
}

class Test {
  String subjectName;
  String title;
  DateTime date;
  int score;
  List<Question> questions;

  Test({
    required this.subjectName,
    required this.title,
    required this.date,
    required this.score,
    required this.questions,
  });

  Map<String, dynamic> toJson() {
    return {
      'subjectName': subjectName,
      'title': title,
      'date': date.toIso8601String(),
      'score': score,
      'questions': questions.map((q) => q.toJson()).toList(),
    };
  }

  static Test fromJson(Map<String, dynamic> json) {
    return Test(
      subjectName: json['subjectName'] ?? 'مادة',
      title: json['title'] ?? 'اختبار',
      date: DateTime.parse(json['date'] ?? DateTime.now().toIso8601String()),
      score: json['score'] ?? 0,
      questions: (json['questions'] as List? ?? [])
          .map((q) => Question.fromJson(q))
          .toList(),
    );
  }
}

class Question {
  String text;
  List<String> options;
  int correctAnswerIndex;
  String explanation;
  String? imagePath;
  Difficulty difficulty;

  Question({
    required this.text,
    required this.options,
    required this.correctAnswerIndex,
    required this.explanation,
    this.imagePath,
    required this.difficulty,
  });

  Map<String, dynamic> toJson() {
    return {
      'text': text,
      'options': options,
      'correctAnswerIndex': correctAnswerIndex,
      'explanation': explanation,
      'imagePath': imagePath,
      'difficulty': difficulty.index,
    };
  }

  static Question fromJson(Map<String, dynamic> json) {
    return Question(
      text: json['text'] ?? 'سؤال',
      options: List<String>.from(json['options'] ?? ['اختيار ١', 'اختيار ٢', 'اختيار ٣', 'اختيار ٤']),
      correctAnswerIndex: json['correctAnswerIndex'] ?? 0,
      explanation: json['explanation'] ?? 'شرح',
      imagePath: json['imagePath'],
      difficulty: Difficulty.values[json['difficulty'] ?? 1],
    );
  }
}

enum Difficulty { easy, medium, hard }

// نموذج رد DeepSeek
class DeepSeekResponse {
  final String content;
  final Map<String, dynamic>? metadata;

  DeepSeekResponse({required this.content, this.metadata});

  factory DeepSeekResponse.fromJson(Map<String, dynamic> json) {
    return DeepSeekResponse(
      content: json['choices'][0]['message']['content'],
      metadata: json,
    );
  }
}

// خدمة DeepSeek الرئيسية
class DeepSeekService {
  static const String _baseUrl = 'https://api.deepseek.com';
  static String _apiKey = '';
  static final FlutterSecureStorage _secureStorage = FlutterSecureStorage();

  static Future<void> setApiKey(String key) async {
    _apiKey = key;
    await _secureStorage.write(key: 'deepseek_api_key', value: key);
  }

  static Future<void> loadApiKey() async {
    _apiKey = await _secureStorage.read(key: 'deepseek_api_key') ?? '';
  }

  static Future<DeepSeekResponse> sendMessage({
    required String message,
    required String context,
    int maxTokens = 2000,
  }) async {
    try {
      if (_apiKey.isEmpty) {
        throw Exception('مفتاح API غير موجود');
      }

      final response = await http.post(
        Uri.parse('$_baseUrl/chat/completions'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_apiKey',
        },
        body: jsonEncode({
          'model': 'deepseek-chat',
          'messages': [
            {
              'role': 'system',
              'content': 'أنت مساعد تعليمي ذكي لطلاب الجامعات التحضيرية في سوريا. '
                  'تتحدث باللغة العربية الفصحى البسيطة. '
                  'تشرح المفاهيم بطريقة سهلة مع أمثلة عملية. '
                  'تستخدم التشبيهات والرسوم الذهنية في الشرح. '
                  'تقدم نصائح دراسية عملية. '
                  'تحلل المحتوى التعليمي وتبسطه.'
            },
            {
              'role': 'user',
              'content': 'السياق: $context\n\nالسؤال/المهمة: $message'
            }
          ],
          'max_tokens': maxTokens,
          'temperature': 0.7,
        }),
      );

      if (response.statusCode == 200) {
        return DeepSeekResponse.fromJson(jsonDecode(response.body));
      } else {
        throw Exception('فشل في الاتصال: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('خطأ في DeepSeek: $e');
    }
  }

  static Future<String> analyzePDF(File pdfFile) async {
    try {
      final bytes = await pdfFile.readAsBytes();
      final PdfDocument pdf = PdfDocument(inputBytes: bytes);
      final String extractedText = PdfTextExtractor(pdf).extractText();
      await pdf.dispose();

      final response = await sendMessage(
        message: '''
        قم بتحليل هذا الملف التعليمي وتحويله إلى:
        1. مفاهيم رئيسية
        2. نقاط مهمة
        3. أسئلة فهم
        4. ملخص ذكي
        5. اقتراحات للشرح التفاعلي
        ''',
        context: extractedText,
        maxTokens: 3000,
      );

      return response.content;
    } catch (e) {
      throw Exception('خطأ في تحليل PDF: $e');
    }
  }

  static Future<String> analyzeImage(File imageFile) async {
    try {
      final inputImage = InputImage.fromFilePath(imageFile);
      final textRecognizer = TextRecognizer(script: TextRecognitionScript.arabic);
      final RecognizedText recognizedText = await textRecognizer.processImage(inputImage);

      String extractedText = '';
      for (var block in recognizedText.blocks) {
        for (var line in block.lines) {
          extractedText += '${line.text}\n';
        }
      }
      await textRecognizer.close();

      final response = await sendMessage(
        message: 'حلل هذا النص المستخرج من صورة محاضرة',
        context: extractedText,
      );

      return response.content;
    } catch (e) {
      throw Exception('خطأ في تحليل الصورة: $e');
    }
  }

  static Future<List<Question>> generateTestFromContent({
    required String content,
    required int numberOfQuestions,
    required Difficulty difficulty,
    required String subject,
  }) async {
    try {
      final response = await sendMessage(
        message: '''
        أنشئ $numberOfQuestions سؤالاً في مادة $subject
        مستوى الصعوبة: ${difficulty.name}
        من المحتوى التالي:
        
        $content
        
        المتطلبات:
        1. كل سؤال يجب أن يكون مفيداً تعليمياً
        2. 4 خيارات لكل سؤال
        3. حدد الإجابة الصحيحة
        4. أضف شرحاً للإجابة
        5. أعد الإجابة بصيغة JSON
        ''',
        context: 'توليد اختبار تعليمي',
        maxTokens: 4000,
      );

      return _parseQuestionsFromResponse(response.content);
    } catch (e) {
      throw Exception('خطأ في توليد الاختبار: $e');
    }
  }

  static Future<StudyPlan> generateSmartStudyPlan({
    required List<Subject> subjects,
    required DateTime examDate,
    required int dailyStudyHours,
    required String studentLevel,
  }) async {
    try {
      final subjectsText = subjects.map((s) => '- ${s.name} (${s.type})').join('\n');

      final response = await sendMessage(
        message: '''
        أنشئ خطة دراسية ذكية مع:
        - المواد: $subjectsText
        - موعد الامتحان: ${examDate.toLocal()}
        - ساعات الدراسة اليومية: $dailyStudyHours
        - مستوى الطالب: $studentLevel
        
        المتطلبات:
        1. توزيع المواد على الأسابيع
        2. تحديد مواعيد المراجعة
        3. اقتراح فترات راحة
        4. أنشئ جدولاً أسبوعياً
        5. أضف نصائح للتركيز
        6. أعد الإجابة بصيغة JSON منظمة
        ''',
        context: 'تخطيط دراسي ذكي',
        maxTokens: 3000,
      );

      return _parseStudyPlanFromResponse(response.content, subjects);
    } catch (e) {
      throw Exception('خطأ في إنشاء الخطة: $e');
    }
  }

  static Future<String> generateVoiceExplanation({
    required String concept,
    required String subject,
    required String studentLevel,
  }) async {
    try {
      final response = await sendMessage(
        message: '''
        اشرح مفهوم "$concept" في مادة $subject
        لمستوى طالب: $studentLevel
        
        المتطلبات:
        1. شرح مسموع (اكتب كما تتحدث)
        2. استخدام أمثلة عملية
        3. تقسيم الشرح إلى أجزاء صغيرة
        4. إضافة تلميحات للفهم
        5. نبرة حماسية وتحفيزية
        ''',
        context: 'شرح صوتي تفاعلي',
      );

      return response.content;
    } catch (e) {
      throw Exception('خطأ في إنشاء الشرح: $e');
    }
  }

  static Future<String> explainDifficultQuestion({
    required Question question,
    required File? sourceFile,
    required String studentName,
  }) async {
    try {
      String fileContext = '';
      if (sourceFile != null) {
        fileContext = 'هذا السؤال من ملف: ${sourceFile.path}';
      }

      final response = await sendMessage(
        message: '''
        الطالب $studentName وجد هذا السؤال صعباً:
        السؤال: ${question.text}
        الخيارات: ${question.options.join('، ')}
        الإجابة الصحيحة: ${question.options[question.correctAnswerIndex]}
        
        المطلوب:
        1. شرح لماذا هذا السؤال صعب
        2. طريقة سهلة لحله
        3. نصائح لأسئلة مشابهة
        4. مثال إضافي للتوضيح
        $fileContext
        ''',
        context: 'شرح سؤال صعب',
      );

      return response.content;
    } catch (e) {
      throw Exception('خطأ في شرح السؤال: $e');
    }
  }

  static Future<List<String>> generateMotivationalNotifications({
    required String studentName,
    required double progress,
    required String timeOfDay,
    required int streakDays,
  }) async {
    try {
      final response = await sendMessage(
        message: '''
        أنشئ 5 رسائل تحفيزية للطالب $studentName
        
        المعلومات:
        - التقدم: ${progress}%
        - وقت اليوم: $timeOfDay
        - أيام متتالية: $streakDays أيام
        
        المتطلبات:
        1. رسائل قصيرة ومؤثرة
        2. تتناسب مع وقت اليوم
        3. تشجع على الاستمرار
        4. باللغة العربية البسيطة
        5. مبنية على تقدم الطالب
        ''',
        context: 'رسائل تحفيزية ذكية',
      );

      return _parseNotificationsFromResponse(response.content);
    } catch (e) {
      return [
        'أنت متميز! استمر في التقدم 💪',
        'كل خطوة تقربك من هدفك 🎯',
        'التعلم استثمار في مستقبلك 📚',
        'لا تتوقف، أنت على الطريق الصحيح 🚀',
        'تذكر: العظماء واجهوا التحديات مثلك ✨'
      ];
    }
  }

  static List<Question> _parseQuestionsFromResponse(String response) {
    try {
      final jsonStart = response.indexOf('{');
      final jsonEnd = response.lastIndexOf('}') + 1;

      if (jsonStart == -1 || jsonEnd == -1) {
        throw Exception('لا يوجد JSON في الرد');
      }

      final jsonString = response.substring(jsonStart, jsonEnd);
      final jsonData = jsonDecode(jsonString);

      final questions = (jsonData['questions'] as List).map((q) {
        return Question(
          text: q['question'] ?? 'سؤال',
          options: List<String>.from(q['options'] ?? []),
          correctAnswerIndex: q['correctAnswer'] ?? 0,
          explanation: q['explanation'] ?? 'شرح',
          difficulty: Difficulty.values.firstWhere(
            (d) => d.name == q['difficulty'],
            orElse: () => Difficulty.medium,
          ),
        );
      }).toList();

      return questions;
    } catch (e) {
      return [
        Question(
          text: 'ما هو المفهوم الرئيسي في هذا المحتوى؟',
          options: ['المفهوم أ', 'المفهوم ب', 'المفهوم ج', 'المفهوم د'],
          correctAnswerIndex: 0,
          explanation: 'هذا هو الشرح التفصيلي للإجابة الصحيحة',
          difficulty: Difficulty.medium,
        ),
      ];
    }
  }

  static StudyPlan _parseStudyPlanFromResponse(String response, List<Subject> subjects) {
    try {
      final jsonStart = response.indexOf('{');
      final jsonEnd = response.lastIndexOf('}') + 1;

      if (jsonStart == -1 || jsonEnd == -1) {
        throw Exception('لا يوجد JSON في الرد');
      }

      final jsonString = response.substring(jsonStart, jsonEnd);
      final jsonData = jsonDecode(jsonString);

      return StudyPlan(
        title: jsonData['title'] ?? 'خطة دراسية ذكية',
        startDate: DateTime.now(),
        endDate: DateTime.now().add(const Duration(days: 30)),
        sessions: (jsonData['sessions'] as List? ?? []).map((s) {
          return StudySession(
            subjectName: s['subject'] ?? subjects.first.name,
            date: DateTime.parse(s['date'] ?? DateTime.now().toIso8601String()),
            duration: s['duration'] ?? 60,
            topic: s['topic'] ?? 'موضوع المادة',
            completed: false,
          );
        }).toList(),
        progress: 0.0,
      );
    } catch (e) {
      return StudyPlan(
        title: 'خطة دراسية ذكية',
        startDate: DateTime.now(),
        endDate: DateTime.now().add(const Duration(days: 30)),
        sessions: subjects.map((subject) {
          return StudySession(
            subjectName: subject.name,
            date: DateTime.now(),
            duration: 120,
            topic: 'مقدمة في ${subject.name}',
            completed: false,
          );
        }).toList(),
      );
    }
  }

  static List<String> _parseNotificationsFromResponse(String response) {
    try {
      final lines = response.split('\n');
      final notifications = lines
          .where((line) =>
              line.trim().isNotEmpty &&
              !line.contains('{') &&
              !line.contains('}') &&
              line.length > 10)
          .take(5)
          .toList();

      if (notifications.length >= 3) {
        return notifications;
      }
    } catch (e) {
      // تجاهل الخطأ
    }

    return [
      '🌞 صباح الخير! يوم دراسي مميز ينتظرك',
      '📚 تذكر: العلم نور والجهل ظلام',
      '💪 أنت أقوى من أي تحدٍ يواجهك',
      '🎯 كل ساعة دراسة تقربك من حلمك',
      '✨ النجاح رحلة، وكل يوم خطوة جديدة'
    ];
  }
}

class FileProcessor {
  static Future<List<String>> processUploadedFiles(List<PlatformFile> files) async {
    final List<String> processedContents = [];

    for (final file in files) {
      if (file.path == null) {
        processedContents.add('❌ الملف ${file.name} لا يحتوي على مسار');
        continue;
      }
      final filePath = file.path!;
      final extension = filePath.split('.').last.toLowerCase();

      try {
        String content;

        if (extension == 'pdf') {
          content = await DeepSeekService.analyzePDF(File(filePath));
        } else if (['jpg', 'jpeg', 'png', 'bmp'].contains(extension)) {
          content = await DeepSeekService.analyzeImage(File(filePath));
        } else if (extension == 'txt') {
          content = await File(filePath).readAsString();
          final response = await DeepSeekService.sendMessage(
            message: 'حلل هذا النص التعليمي',
            context: content,
          );
          content = response.content;
        } else {
          content = 'نوع الملف غير مدعوم: $extension';
        }

        processedContents.add('''
        📄 ملف: ${file.name}
        📊 الحجم: ${(file.size / 1024 / 1024).toStringAsFixed(2)} ميجابايت
        🔍 التحليل:
        $content
        ''');
      } catch (e) {
        processedContents.add('❌ خطأ في معالجة الملف ${file.name}: $e');
      }
    }

    return processedContents;
  }
}

class TextToSpeechService {
  static final FlutterTts tts = FlutterTts();
  static bool _isInitialized = false;

  static Future<void> _initialize() async {
    if (!_isInitialized) {
      await tts.setLanguage('ar-SA');
      await tts.setPitch(1.0);
      await tts.setSpeechRate(0.5);
      _isInitialized = true;
    }
  }

  static Future<void> speak(String text) async {
    await _initialize();
    await tts.speak(text);
  }

  static Future<void> stop() async {
    await tts.stop();
  }

  static Future<void> setRate(double rate) async {
    await _initialize();
    await tts.setSpeechRate(rate);
  }
}

class UserProvider extends ChangeNotifier {
  User? _user;
  User? get user => _user;
  bool get isRegistered => _user != null;

  final SharedPreferences _prefs;

  UserProvider(this._prefs) {
    _loadUser();
  }

  void _loadUser() {
    final userJson = _prefs.getString('user');
    if (userJson != null) {
      try {
        _user = User.fromJson(jsonDecode(userJson));
      } catch (e) {
        print('خطأ في تحميل بيانات المستخدم: $e');
      }
    }
    notifyListeners();
  }

  void registerUser(User newUser) {
    _user = newUser;
    _prefs.setString('user', jsonEncode(newUser.toJson()));
    notifyListeners();
  }

  void updateUser(User updatedUser) {
    _user = updatedUser;
    _prefs.setString('user', jsonEncode(updatedUser.toJson()));
    notifyListeners();
  }

  void logout() {
    _user = null;
    _prefs.remove('user');
    notifyListeners();
  }
}

class ThemeProvider extends ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.system;
  ThemeMode get themeMode => _themeMode;

  void setThemeMode(ThemeMode mode) {
    _themeMode = mode;
    notifyListeners();
  }

  void toggleTheme() {
    _themeMode = _themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
  }
}

class StudyPlanProvider extends ChangeNotifier {
  List<StudyPlan> _plans = [];
  List<StudyPlan> get plans => _plans;

  final SharedPreferences _prefs;

  StudyPlanProvider(this._prefs) {
    _loadPlans();
  }

  void _loadPlans() {
    final plansJson = _prefs.getStringList('studyPlans');
    if (plansJson != null) {
      _plans = plansJson
          .map((p) {
            try {
              return StudyPlan.fromJson(jsonDecode(p));
            } catch (e) {
              print('خطأ في تحميل الخطة: $e');
              return null;
            }
          })
          .where((plan) => plan != null)
          .cast<StudyPlan>()
          .toList();
    }
    notifyListeners();
  }

  void addPlan(StudyPlan plan) {
    _plans.add(plan);
    _savePlans();
    notifyListeners();
  }

  void updatePlan(int index, StudyPlan plan) {
    _plans[index] = plan;
    _savePlans();
    notifyListeners();
  }

  void deletePlan(int index) {
    _plans.removeAt(index);
    _savePlans();
    notifyListeners();
  }

  void _savePlans() {
    final plansJson = _plans.map((p) => jsonEncode(p.toJson())).toList();
    _prefs.setStringList('studyPlans', plansJson);
  }
}

class TestProvider extends ChangeNotifier {
  List<Test> _tests = [];
  List<Test> get tests => _tests;

  final SharedPreferences _prefs;

  TestProvider(this._prefs) {
    _loadTests();
  }

  void _loadTests() {
    final testsJson = _prefs.getStringList('tests');
    if (testsJson != null) {
      _tests = testsJson
          .map((t) {
            try {
              return Test.fromJson(jsonDecode(t));
            } catch (e) {
              print('خطأ في تحميل الاختبار: $e');
              return null;
            }
          })
          .where((test) => test != null)
          .cast<Test>()
          .toList();
    }
    notifyListeners();
  }

  void addTest(Test test) {
    _tests.add(test);
    _saveTests();
    notifyListeners();
  }

  void deleteTest(int index) {
    _tests.removeAt(index);
    _saveTests();
    notifyListeners();
  }

  void _saveTests() {
    final testsJson = _tests.map((t) => jsonEncode(t.toJson())).toList();
    _prefs.setStringList('tests', testsJson);
  }
}

class AppTheme {
  static ThemeData lightTheme = ThemeData(
    primarySwatch: Colors.blue,
    primaryColor: const Color(0xFF1E88E5),
    scaffoldBackgroundColor: const Color(0xFFF5F7FA),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.white,
      elevation: 0,
      titleTextStyle: GoogleFonts.cairo(
        color: const Color(0xFF1E88E5),
        fontSize: 24,
        fontWeight: FontWeight.bold,
      ),
      iconTheme: const IconThemeData(color: Color(0xFF1E88E5)),
    ),
    textTheme: TextTheme(
      displayLarge: GoogleFonts.cairo(
        fontSize: 32,
        fontWeight: FontWeight.bold,
        color: const Color(0xFF1E88E5),
      ),
      displayMedium: GoogleFonts.cairo(
        fontSize: 24,
        fontWeight: FontWeight.w600,
        color: Colors.black,
      ),
      bodyLarge: GoogleFonts.cairo(
        fontSize: 18,
        color: const Color(0xFF444444),
      ),
      bodyMedium: GoogleFonts.cairo(
        fontSize: 16,
        color: const Color(0xFF666666),
      ),
    ),
    colorScheme: const ColorScheme.light(
      primary: Color(0xFF1E88E5),
      secondary: Color(0xFFFF9800),
      surface: Colors.white,
      background: Color(0xFFF5F7FA),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      contentPadding: const EdgeInsets.all(16),
    ),
    cardTheme: CardTheme(
      elevation: 6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      color: Colors.white,
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: Color(0xFF1E88E5),
      foregroundColor: Colors.white,
    ),
  );

  static ThemeData darkTheme = ThemeData(
    primarySwatch: Colors.blue,
    primaryColor: const Color(0xFF64B5F6),
    scaffoldBackgroundColor: const Color(0xFF121212),
    appBarTheme: AppBarTheme(
      backgroundColor: const Color(0xFF1E1E1E),
      elevation: 0,
      titleTextStyle: GoogleFonts.cairo(
        color: const Color(0xFF64B5F6),
        fontSize: 24,
        fontWeight: FontWeight.bold,
      ),
      iconTheme: const IconThemeData(color: Color(0xFF64B5F6)),
    ),
    textTheme: TextTheme(
      displayLarge: GoogleFonts.cairo(
        fontSize: 32,
        fontWeight: FontWeight.bold,
        color: const Color(0xFF64B5F6),
      ),
      displayMedium: GoogleFonts.cairo(
        fontSize: 24,
        fontWeight: FontWeight.w600,
        color: Colors.white,
      ),
      bodyLarge: GoogleFonts.cairo(
        fontSize: 18,
        color: const Color(0xFFCCCCCC),
      ),
      bodyMedium: GoogleFonts.cairo(
        fontSize: 16,
        color: const Color(0xFFAAAAAA),
      ),
    ),
    colorScheme: const ColorScheme.dark(
      primary: Color(0xFF64B5F6),
      secondary: Color(0xFFFFB74D),
      surface: Color(0xFF1E1E1E),
      background: Color(0xFF121212),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFF1E1E1E),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      contentPadding: const EdgeInsets.all(16),
    ),
    cardTheme: CardTheme(
      elevation: 6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      color: const Color(0xFF1E1E1E),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: Color(0xFF64B5F6),
      foregroundColor: Colors.black,
    ),
  );
}

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final TextEditingController _nameController = TextEditingController();
  final List<Subject> _subjects = [];
  final TextEditingController _subjectNameController = TextEditingController();
  final TextEditingController _apiKeyController = TextEditingController();
  String _selectedType = 'نظري';
  Color _selectedColor = Colors.blue;

  final List<Color> _availableColors = [
    Colors.blue,
    Colors.red,
    Colors.green,
    Colors.orange,
    Colors.purple,
    Colors.teal,
    Colors.pink,
    Colors.indigo,
  ];

  void _addSubject() {
    if (_subjectNameController.text.isNotEmpty) {
      setState(() {
        _subjects.add(Subject(
          name: _subjectNameController.text,
          type: _selectedType,
          color: _selectedColor,
          topics: [],
        ));
        _subjectNameController.clear();
      });
    }
  }

  void _registerUser() {
    if (_nameController.text.isEmpty || _subjects.isEmpty) return;

    final newUser = User(
      name: _nameController.text,
      subjects: _subjects,
    );

    if (_apiKeyController.text.isNotEmpty) {
      DeepSeekService.setApiKey(_apiKeyController.text);
    }

    final userProvider = Provider.of<UserProvider>(context, listen: false);
    userProvider.registerUser(newUser);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 50),
            Center(
              child: Column(
                children: [
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF1E88E5), Color(0xFF0D47A1)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(25),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.blue.withOpacity(0.3),
                          blurRadius: 15,
                          spreadRadius: 3,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.school,
                      size: 50,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'تحضيرية',
                    style: GoogleFonts.cairo(
                      fontSize: 42,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF1E88E5),
                      letterSpacing: 1.5,
                    ),
                  ),
                  Text(
                    'رفيقك الذكي للتحضير الجامعي',
                    style: GoogleFonts.cairo(
                      fontSize: 18,
                      color: Colors.grey[700],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),
            Text(
              'ما اسمك؟',
              style: GoogleFonts.cairo(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF1E88E5),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _nameController,
              decoration: InputDecoration(
                hintText: 'أدخل اسمك هنا...',
                prefixIcon: const Icon(Icons.person, color: Color(0xFF1E88E5)),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Colors.grey[100],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'مفتاح DeepSeek API (اختياري)',
              style: GoogleFonts.cairo(
                fontSize: 16,
                color: const Color(0xFF1E88E5),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _apiKeyController,
              decoration: InputDecoration(
                hintText: 'أدخل مفتاح API للحصول على ميزات متقدمة',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              obscureText: true,
            ),
            const SizedBox(height: 30),
            Text(
              'أضف المواد التي تدرسها:',
              style: GoogleFonts.cairo(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF1E88E5),
              ),
            ),
            const SizedBox(height: 10),
            Card(
              elevation: 3,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    TextField(
                      controller: _subjectNameController,
                      decoration: InputDecoration(
                        labelText: 'اسم المادة',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 15),
                    DropdownButtonFormField<String>(
                      value: _selectedType,
                      items: ['نظري', 'عملي']
                          .map((type) => DropdownMenuItem(
                                value: type,
                                child: Text(type),
                              ))
                          .toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedType = value!;
                        });
                      },
                      decoration: InputDecoration(
                        labelText: 'نوع المادة',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 15),
                    Text(
                      'اختر لون للمادة:',
                      style: GoogleFonts.cairo(fontSize: 16),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 50,
                      child: ListView.builder(
                          shrinkWrap: true,
  physics: NeverScrollableScrollPhysics(),
                        scrollDirection: Axis.horizontal,
                        itemCount: _availableColors.length,
                        itemBuilder: (context, index) {
                          final color = _availableColors[index];
                          return GestureDetector(
                            onTap: () {
                              setState(() {
                                _selectedColor = color;
                              });
                            },
                            child: Container(
                              width: 40,
                              height: 40,
                              margin: const EdgeInsets.only(right: 10),
                              decoration: BoxDecoration(
                                color: color,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: _selectedColor == color
                                      ? Colors.black
                                      : Colors.transparent,
                                  width: 3,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: _addSubject,
                      child: const Text('إضافة المادة'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'موادك:',
              style: GoogleFonts.cairo(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: _subjects.map((subject) {
                return Chip(
                  label: Text(subject.name),
                  backgroundColor: subject.color.withOpacity(0.2),
                  deleteIconColor: subject.color,
                  onDeleted: () {
                    setState(() {
                      _subjects.remove(subject);
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              height: 60,
              child: ElevatedButton(
                onPressed: _registerUser,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1E88E5),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  elevation: 5,
                ),
                child: Text(
                  'ابدأ الرحلة التعليمية',
                  style: GoogleFonts.cairo(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _currentIndex = 0;

  final List<Widget> _pages = [
    const HomeContentPage(),
    const StudyPlanPage(),
    const TestsPage(),
    const SettingsPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        type: BottomNavigationBarType.fixed,
        selectedLabelStyle: GoogleFonts.cairo(),
        unselectedLabelStyle: GoogleFonts.cairo(),
        selectedItemColor: const Color(0xFF1E88E5),
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'الرئيسية',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_today),
            label: 'الخطة',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.quiz),
            label: 'الاختبارات',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings),
            label: 'الإعدادات',
          ),
        ],
      ),
    );
  }
}

class HomeContentPage extends StatefulWidget {
  const HomeContentPage({super.key});

  @override
  State<HomeContentPage> createState() => _HomeContentPageState();
}

class _HomeContentPageState extends State<HomeContentPage> {
  Future<void> _uploadAndAnalyzeFiles() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        allowMultiple: true,
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'txt'],
      );

      if (result != null) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: Text('جاري تحليل الملفات...', style: GoogleFonts.cairo()),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 20),
                Text('DeepSeek يحلل ${result.files.length} ملف...',
                    style: GoogleFonts.cairo()),
              ],
            ),
          ),
        );

        final results = await FileProcessor.processUploadedFiles(result.files);

        if (mounted) {
          Navigator.pop(context);
        }

        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: Text('نتائج التحليل', style: GoogleFonts.cairo()),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: results
                    .map((r) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Text(r, style: GoogleFonts.cairo()),
                        ))
                    .toList(),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('إغلاق', style: GoogleFonts.cairo()),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: Text('حفظ النتائج', style: GoogleFonts.cairo()),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطأ في رفع الملفات: $e', style: GoogleFonts.cairo()),
          ),
        );
      }
    }
  }

  Widget _buildFeatureCard(
      String title, IconData icon, Color color, VoidCallback onTap) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 40, color: color),
              const SizedBox(height: 10),
              Text(
                title,
                style: GoogleFonts.cairo(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = Provider.of<UserProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'تحضيرية',
          style: GoogleFonts.cairo(
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications),
            onPressed: () {},
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1E88E5), Color(0xFF0D47A1)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.blue.withOpacity(0.3),
                    blurRadius: 15,
                    spreadRadius: 3,
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'مرحباً ${userProvider.user?.name ?? "ضيف"}!',
                    style: GoogleFonts.cairo(
                      fontSize: 24,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'جاهز لبدء رحلة التعلم؟',
                    style: GoogleFonts.cairo(
                      fontSize: 16,
                      color: Colors.white.withOpacity(0.9),
                    ),
                  ),
                  const SizedBox(height: 15),
                  ElevatedButton(
                    onPressed: () {},
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF1E88E5),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(
                      'ابدأ التعلم الآن',
                      style: GoogleFonts.cairo(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),
            Text(
              'موادك الدراسية',
              style: GoogleFonts.cairo(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF1E88E5),
              ),
            ),
            const SizedBox(height: 15),
            SizedBox(
              height: 150,
              child: userProvider.user?.subjects.isEmpty ?? true
                  ? Center(
                      child: Text(
                        'لم تقم بإضافة أي مواد بعد',
                        style: GoogleFonts.cairo(),
                      ),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
  physics: NeverScrollableScrollPhysics(),
                      scrollDirection: Axis.horizontal,
                      itemCount: userProvider.user!.subjects.length,
                      itemBuilder: (context, index) {
                        final subject = userProvider.user!.subjects[index];
                        return Container(
                          width: 140,
                          margin: const EdgeInsets.only(right: 15),
                          padding: const EdgeInsets.all(15),
                          decoration: BoxDecoration(
                            color: subject.color.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: subject.color.withOpacity(0.3),
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                subject.type == 'نظري'
                                    ? Icons.menu_book
                                    : Icons.science,
                                size: 40,
                                color: subject.color,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                subject.name,
                                style: GoogleFonts.cairo(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: subject.color,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 5),
                              Text(
                                subject.type,
                                style: GoogleFonts.cairo(
                                  fontSize: 12,
                                  color: subject.color,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
            const SizedBox(height: 30),
            Text(
              'المميزات الرئيسية',
              style: GoogleFonts.cairo(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF1E88E5),
              ),
            ),
            const SizedBox(height: 15),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 1.2,
              crossAxisSpacing: 15,
              mainAxisSpacing: 15,
              children: [
                _buildFeatureCard(
                  'شرح تفاعلي',
                  Icons.menu_book,
                  Colors.blue,
                  () {},
                ),
                _buildFeatureCard(
                  'اختبارات ذكية',
                  Icons.quiz,
                  Colors.green,
                  () {},
                ),
                _buildFeatureCard(
                  'الذكاء الاصطناعي',
                  Icons.psychology,
                  Colors.orange,
                  () {},
                ),
                _buildFeatureCard(
                  'رفع الملفات',
                  Icons.upload_file,
                  Colors.deepPurple,
                  _uploadAndAnalyzeFiles,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class StudyPlanPage extends StatefulWidget {
  const StudyPlanPage({super.key});

  @override
  State<StudyPlanPage> createState() => _StudyPlanPageState();
}

class _StudyPlanPageState extends State<StudyPlanPage> {
  @override
  Widget build(BuildContext context) {
    final planProvider = Provider.of<StudyPlanProvider>(context);
    final userProvider = Provider.of<UserProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'الخطة الدراسية',
          style: GoogleFonts.cairo(
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () {
              _showCreatePlanDialog(context, userProvider, planProvider);
            },
            tooltip: 'إنشاء خطة جديدة',
          ),
        ],
      ),
      body: planProvider.plans.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.calendar_today,
                    size: 80,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'لا توجد خطط دراسية بعد',
                    style: GoogleFonts.cairo(
                      fontSize: 20,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'أنشئ خطة دراسية لتبدأ رحلتك التعليمية',
                    style: GoogleFonts.cairo(
                      fontSize: 16,
                      color: Colors.grey[500],
                    ),
                  ),
                ],
              ),
            )
          : ListView.builder(
              shrinkWrap: true,
  physics: NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              itemCount: planProvider.plans.length,
              itemBuilder: (context, index) {
                final plan = planProvider.plans[index];
                return _buildPlanCard(plan, index, planProvider);
              },
            ),
    );
  }

  Widget _buildPlanCard(
      StudyPlan plan, int index, StudyPlanProvider planProvider) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      margin: const EdgeInsets.only(bottom: 15),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.calendar_today,
                    color: Colors.blue,
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        plan.title,
                        style: GoogleFonts.cairo(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '${plan.startDate.day}/${plan.startDate.month}/${plan.startDate.year} - '
                        '${plan.endDate.day}/${plan.endDate.month}/${plan.endDate.year}',
                        style: GoogleFonts.cairo(
                          fontSize: 14,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton(
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      child: Text('تعديل', style: GoogleFonts.cairo()),
                      onTap: () {},
                    ),
                    PopupMenuItem(
                      child: Text('حذف', style: GoogleFonts.cairo()),
                      onTap: () {
                        planProvider.deletePlan(index);
                      },
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 15),
            LinearProgressIndicator(
              value: plan.progress / 100,
              backgroundColor: Colors.grey[200],
              valueColor: AlwaysStoppedAnimation<Color>(Colors.blue),
              borderRadius: BorderRadius.circular(10),
              minHeight: 10,
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${plan.progress.toStringAsFixed(0)}% مكتمل',
                  style: GoogleFonts.cairo(
                    fontSize: 14,
                    color: Colors.blue,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                ElevatedButton(
                  onPressed: () {},
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(
                    'متابعة',
                    style: GoogleFonts.cairo(),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showCreatePlanDialog(BuildContext context, UserProvider userProvider,
      StudyPlanProvider planProvider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'إنشاء خطة دراسية',
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView(
            shrinkWrap: true,
            children: [
              ListTile(
                leading: const Icon(Icons.auto_awesome, color: Colors.blue),
                title: Text('خطة ذكية', style: GoogleFonts.cairo()),
                subtitle: Text('إنشاء خطة باستخدام الذكاء الاصطناعي',
                    style: GoogleFonts.cairo()),
                onTap: () {
                  Navigator.pop(context);
                  _showSmartPlanDialog(context, userProvider, planProvider);
                },
              ),
              ListTile(
                leading: const Icon(Icons.edit, color: Colors.green),
                title: Text('خطة يدوية', style: GoogleFonts.cairo()),
                subtitle:
                    Text('إنشاء خطة مخصصة يدوياً', style: GoogleFonts.cairo()),
                onTap: () {
                  Navigator.pop(context);
                  _showManualPlanDialog(context, userProvider, planProvider);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSmartPlanDialog(BuildContext context, UserProvider userProvider,
      StudyPlanProvider planProvider) {
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: Text(
              'الخطة الذكية',
              style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'سيقوم الذكاء الاصطناعي بإنشاء خطة دراسية مخصصة لك بناء على:',
                  style: GoogleFonts.cairo(),
                ),
                const SizedBox(height: 20),
                Text(
                  '1. المواد المضافة',
                  style: GoogleFonts.cairo(),
                ),
                Text(
                  '2. وقت الامتحانات',
                  style: GoogleFonts.cairo(),
                ),
                Text(
                  '3. ساعات الدراسة المتاحة',
                  style: GoogleFonts.cairo(),
                ),
                const SizedBox(height: 20),
                const CircularProgressIndicator(),
                const SizedBox(height: 20),
                Text(
                  'جاري إنشاء الخطة الذكية...',
                  style: GoogleFonts.cairo(),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('إلغاء', style: GoogleFonts.cairo()),
              ),
              ElevatedButton(
                onPressed: () {
                  final newPlan = StudyPlan(
                    title:
                        'خطة ذكية ${DateTime.now().day}/${DateTime.now().month}',
                    startDate: DateTime.now(),
                    endDate: DateTime.now().add(const Duration(days: 30)),
                    sessions: [],
                  );
                  planProvider.addPlan(newPlan);
                  Navigator.pop(context);
                },
                child: Text('إنشاء', style: GoogleFonts.cairo()),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showManualPlanDialog(BuildContext context, UserProvider userProvider,
      StudyPlanProvider planProvider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'خطة يدوية',
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              decoration: InputDecoration(
                labelText: 'اسم الخطة',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 15),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    decoration: InputDecoration(
                      labelText: 'تاريخ البداية',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onTap: () {},
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    decoration: InputDecoration(
                      labelText: 'تاريخ النهاية',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onTap: () {},
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('إلغاء', style: GoogleFonts.cairo()),
          ),
          ElevatedButton(
            onPressed: () {
              final newPlan = StudyPlan(
                title: 'خطة يدوية',
                startDate: DateTime.now(),
                endDate: DateTime.now().add(const Duration(days: 30)),
                sessions: [],
              );
              planProvider.addPlan(newPlan);
              Navigator.pop(context);
            },
            child: Text('إنشاء', style: GoogleFonts.cairo()),
          ),
        ],
      ),
    );
  }
}

class TestsPage extends StatefulWidget {
  const TestsPage({super.key});

  @override
  State<TestsPage> createState() => _TestsPageState();
}

class _TestsPageState extends State<TestsPage> {
  @override
  Widget build(BuildContext context) {
    final testProvider = Provider.of<TestProvider>(context);
    final userProvider = Provider.of<UserProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'الاختبارات التفاعلية',
          style: GoogleFonts.cairo(
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () {
              _showCreateTestDialog(context, userProvider, testProvider);
            },
            tooltip: 'إنشاء اختبار جديد',
          ),
        ],
      ),
      body: testProvider.tests.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.quiz,
                    size: 80,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'لا توجد اختبارات بعد',
                    style: GoogleFonts.cairo(
                      fontSize: 20,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'أنشئ اختباراً لتبدأ التحدي',
                    style: GoogleFonts.cairo(
                      fontSize: 16,
                      color: Colors.grey[500],
                    ),
                  ),
                ],
              ),
            )
          : ListView.builder(
              shrinkWrap: true,
  physics: NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              itemCount: testProvider.tests.length,
              itemBuilder: (context, index) {
                final test = testProvider.tests[index];
                return _buildTestCard(test, index, testProvider);
              },
            ),
    );
  }

  Widget _buildTestCard(Test test, int index, TestProvider testProvider) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      margin: const EdgeInsets.only(bottom: 15),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.quiz,
                    color: Colors.green,
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        test.title,
                        style: GoogleFonts.cairo(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '${test.subjectName} - ${test.date.day}/${test.date.month}/${test.date.year}',
                        style: GoogleFonts.cairo(
                          fontSize: 14,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton(
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      child: Text('بدء الاختبار', style: GoogleFonts.cairo()),
                      onTap: () {},
                    ),
                    PopupMenuItem(
                      child: Text('حذف', style: GoogleFonts.cairo()),
                      onTap: () {
                        testProvider.deleteTest(index);
                      },
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 15),
            LinearProgressIndicator(
              value: test.score / 100,
              backgroundColor: Colors.grey[200],
              valueColor: AlwaysStoppedAnimation<Color>(
                test.score >= 70
                    ? Colors.green
                    : test.score >= 50
                        ? Colors.orange
                        : Colors.red,
              ),
              borderRadius: BorderRadius.circular(10),
              minHeight: 10,
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'النتيجة: ${test.score}%',
                  style: GoogleFonts.cairo(
                    fontSize: 14,
                    color: Colors.green,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${test.questions.length} سؤال',
                  style: GoogleFonts.cairo(
                    fontSize: 14,
                    color: Colors.blue,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showCreateTestDialog(BuildContext context, UserProvider userProvider,
      TestProvider testProvider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'إنشاء اختبار جديد',
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView(
            shrinkWrap: true,
            children: [
              Text(
                'اختر نوع الاختبار:',
                style: GoogleFonts.cairo(fontSize: 16),
              ),
              const SizedBox(height: 20),
              ListTile(
                leading: const Icon(Icons.auto_awesome, color: Colors.blue),
                title: Text('اختبار ذكي', style: GoogleFonts.cairo()),
                subtitle: Text('إنشاء اختبار باستخدام الذكاء الاصطناعي',
                    style: GoogleFonts.cairo()),
                onTap: () {
                  Navigator.pop(context);
                  _showSmartTestDialog(context, userProvider, testProvider);
                },
              ),
              ListTile(
                leading: const Icon(Icons.edit, color: Colors.green),
                title: Text('اختبار يدوي', style: GoogleFonts.cairo()),
                subtitle:
                    Text('إنشاء اختبار مخصص يدوياً', style: GoogleFonts.cairo()),
                onTap: () {
                  Navigator.pop(context);
                  _showManualTestDialog(context, userProvider, testProvider);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSmartTestDialog(BuildContext context, UserProvider userProvider,
      TestProvider testProvider) {
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: Text(
              'الاختبار الذكي',
              style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'سيقوم الذكاء الاصطناعي بإنشاء اختبار مخصص لك بناء على:',
                  style: GoogleFonts.cairo(),
                ),
                const SizedBox(height: 20),
                Text(
                  '1. المواد المضافة',
                  style: GoogleFonts.cairo(),
                ),
                Text(
                  '2. مستوى الصعوبة المطلوب',
                  style: GoogleFonts.cairo(),
                ),
                Text(
                  '3. عدد الأسئلة',
                  style: GoogleFonts.cairo(),
                ),
                const SizedBox(height: 20),
                const CircularProgressIndicator(),
                const SizedBox(height: 20),
                Text(
                  'جاري إنشاء الاختبار الذكي...',
                  style: GoogleFonts.cairo(),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('إلغاء', style: GoogleFonts.cairo()),
              ),
              ElevatedButton(
                onPressed: () {
                  final newTest = Test(
                    subjectName: userProvider.user!.subjects.isNotEmpty
                        ? userProvider.user!.subjects.first.name
                        : 'رياضيات',
                    title:
                        'اختبار ذكي ${DateTime.now().day}/${DateTime.now().month}',
                    date: DateTime.now(),
                    score: 0,
                    questions: [],
                  );
                  testProvider.addTest(newTest);
                  Navigator.pop(context);
                },
                child: Text('إنشاء', style: GoogleFonts.cairo()),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showManualTestDialog(BuildContext context, UserProvider userProvider,
      TestProvider testProvider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'اختبار يدوي',
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              decoration: InputDecoration(
                labelText: 'عنوان الاختبار',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 15),
            DropdownButtonFormField<String>(
              items: userProvider.user!.subjects
                  .map((subject) => DropdownMenuItem(
                        value: subject.name,
                        child: Text(subject.name),
                      ))
                  .toList(),
              onChanged: (value) {},
              decoration: InputDecoration(
                labelText: 'المادة',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 15),
            TextField(
              decoration: InputDecoration(
                labelText: 'عدد الأسئلة',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('إلغاء', style: GoogleFonts.cairo()),
          ),
          ElevatedButton(
            onPressed: () {
              final newTest = Test(
                subjectName: userProvider.user!.subjects.isNotEmpty
                    ? userProvider.user!.subjects.first.name
                    : 'رياضيات',
                title: 'اختبار يدوي',
                date: DateTime.now(),
                score: 0,
                questions: [],
              );
              testProvider.addTest(newTest);
              Navigator.pop(context);
            },
            child: Text('إنشاء', style: GoogleFonts.cairo()),
          ),
        ],
      ),
    );
  }
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final userProvider = Provider.of<UserProvider>(context);
    final themeProvider = Provider.of<ThemeProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'الإعدادات',
          style: GoogleFonts.cairo(
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'المظهر',
                      style: GoogleFonts.cairo(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF1E88E5),
                      ),
                    ),
                    const SizedBox(height: 15),
                    ListTile(
                      leading: const Icon(Icons.brightness_medium,
                          color: Colors.blue),
                      title: Text('الوضع الليلي', style: GoogleFonts.cairo()),
                      trailing: Switch(
                        value: themeProvider.themeMode == ThemeMode.dark,
                        onChanged: (value) {
                          themeProvider.setThemeMode(
                            value ? ThemeMode.dark : ThemeMode.light,
                          );
                        },
                        activeColor: const Color(0xFF1E88E5),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'الإشعارات',
                      style: GoogleFonts.cairo(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF1E88E5),
                      ),
                    ),
                    const SizedBox(height: 15),
                    ListTile(
                      leading: const Icon(Icons.notifications, color: Colors.blue),
                      title: Text('الإشعارات التحفيزية',
                          style: GoogleFonts.cairo()),
                      subtitle: Text(
                          'كل ${userProvider.user?.notificationInterval} دقيقة',
                          style: GoogleFonts.cairo()),
                      trailing: Switch(
                        value: userProvider.user?.notificationsEnabled ?? true,
                        onChanged: (value) {
                          final updatedUser = userProvider.user!;
                          if (userProvider.user == null) return;
final updatedUser = userProvider.user!; 
                          updatedUser.notificationsEnabled = value;
                          userProvider.updateUser(updatedUser);
                        },
                        activeColor: const Color(0xFF1E88E5),
                      ),
                    ),
                    ListTile(
                      leading: const Icon(Icons.timer, color: Colors.blue),
                      title: Text('فاصل الإشعارات (دقيقة)',
                          style: GoogleFonts.cairo()),
                      trailing: SizedBox(
                        width: 100,
                        child: TextField(
                          decoration: InputDecoration(
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          keyboardType: TextInputType.number,
                          onChanged: (value) {
                            final minutes = int.tryParse(value);
                            if (minutes != null) {
                              final updatedUser = userProvider.user!;
                              if (userProvider.user == null) return;
final updatedUser = userProvider.user!;
                              updatedUser.notificationInterval = minutes;
                              userProvider.updateUser(updatedUser);
                            }
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'نظام التركيز',
                      style: GoogleFonts.cairo(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF1E88E5),
                      ),
                    ),
                    const SizedBox(height: 15),
                    ListTile(
                      leading: const Icon(Icons.block, color: Colors.blue),
                      title:
                          Text('منع التطبيقات الأخرى', style: GoogleFonts.cairo()),
                      subtitle:
                          Text('أثناء وقت الدراسة', style: GoogleFonts.cairo()),
                      trailing: Switch(
                        value: userProvider.user?.studyModeRestricted ?? false,
                        onChanged: (value) {
                          final updatedUser = userProvider.user!;
                          if (userProvider.user == null) return;
final updatedUser = userProvider.user!;
                          updatedUser.studyModeRestricted = value;
                          userProvider.updateUser(updatedUser);
                        },
                        activeColor: const Color(0xFF1E88E5),
                      ),
                    ),
                    ListTile(
                      leading: const Icon(Icons.timer_off, color: Colors.blue),
                      title: Text('وقت العقاب (دقيقة)', style: GoogleFonts.cairo()),
                      subtitle: Text(
                          '${userProvider.user?.focusPenaltyMinutes} دقيقة',
                          style: GoogleFonts.cairo()),
                      trailing: SizedBox(
                        width: 100,
                        child: TextField(
                          decoration: InputDecoration(
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          keyboardType: TextInputType.number,
                          onChanged: (value) {
                            final minutes = int.tryParse(value);
                            if (minutes != null) {
                              final updatedUser = userProvider.user!;
                              if (userProvider.user == null) return;
final updatedUser = userProvider.user!;
                              updatedUser.focusPenaltyMinutes = minutes;
                              userProvider.updateUser(updatedUser);
                            }
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'الذكاء الاصطناعي',
                      style: GoogleFonts.cairo(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF1E88E5),
                      ),
                    ),
                    const SizedBox(height: 15),
                    ListTile(
                      leading: const Icon(Icons.cloud, color: Colors.blue),
                      title: Text('ديب سيك (أونلاين)', style: GoogleFonts.cairo()),
                      subtitle: Text('ذكاء اصطناعي قوي', style: GoogleFonts.cairo()),
                      trailing: Switch(
                        value: userProvider.user?.deepSeekEnabled ?? true,
                        onChanged: (value) {
                          final updatedUser = userProvider.user!;
                          if (userProvider.user == null) return;
final updatedUser = userProvider.user!;
                          updatedUser.deepSeekEnabled = value;
                          userProvider.updateUser(updatedUser);
                        },
                        activeColor: const Color(0xFF1E88E5),
                      ),
                    ),
                    ListTile(
                      leading: const Icon(Icons.storage, color: Colors.blue),
                      title:
                          Text('نموذج محلي (أوفلاين)', style: GoogleFonts.cairo()),
                      subtitle: Text('يعمل بدون إنترنت', style: GoogleFonts.cairo()),
                      trailing: Switch(
                        value: userProvider.user?.localAIEnabled ?? false,
                        onChanged: (value) {
                          final updatedUser = userProvider.user!;
                          if (userProvider.user == null) return;
final updatedUser = userProvider.user!;
                          updatedUser.localAIEnabled = value;
                          userProvider.updateUser(updatedUser);
                        },
                        activeColor: const Color(0xFF1E88E5),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'الإجراءات',
                      style: GoogleFonts.cairo(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF1E88E5),
                      ),
                    ),
                    const SizedBox(height: 15),
                    ListTile(
                      leading: const Icon(Icons.delete, color: Colors.red),
                      title:
                          Text('مسح البيانات المؤقتة', style: GoogleFonts.cairo()),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () {
                        _showClearDataDialog(context, userProvider);
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.person_remove, color: Colors.red),
                      title: Text('حذف حسابي', style: GoogleFonts.cairo()),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () {
                        _showDeleteAccountDialog(context, userProvider);
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 30),
            Center(
              child: Column(
                children: [
                  Text(
                    'تحضيرية - الإصدار 1.0.0',
                    style: GoogleFonts.cairo(
                      fontSize: 14,
                      color: Colors.grey,
                    ),
                  ),
                  Text(
                    '© 2024 جميع الحقوق محفوظة',
                    style: GoogleFonts.cairo(
                      fontSize: 12,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showClearDataDialog(BuildContext context, UserProvider userProvider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'مسح البيانات المؤقتة',
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
        ),
        content: Text(
          'هل أنت متأكد من مسح جميع البيانات المؤقتة؟\nسيتم حذف الملفات المحفوظة مؤقتاً.',
          style: GoogleFonts.cairo(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('إلغاء', style: GoogleFonts.cairo()),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content:
                      Text('تم مسح البيانات المؤقتة', style: GoogleFonts.cairo()),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: Text('تأكيد المسح', style: GoogleFonts.cairo()),
          ),
        ],
      ),
    );
  }

  void _showDeleteAccountDialog(
      BuildContext context, UserProvider userProvider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'حذف الحساب',
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
        ),
        content: Text(
          'هل أنت متأكد من حذف حسابك؟\nسيتم حذف جميع بياناتك بشكل نهائي ولا يمكن استرجاعها.',
          style: GoogleFonts.cairo(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('إلغاء', style: GoogleFonts.cairo()),
          ),
          ElevatedButton(
            onPressed: () {
              userProvider.logout();
              Navigator.pop(context);
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const OnboardingPage()),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: Text('حذف الحساب', style: GoogleFonts.cairo()),
          ),
        ],
      ),
    );
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();
  const AndroidInitializationSettings initializationSettingsAndroid =
      AndroidInitializationSettings('@mipmap/ic_launcher');
  const InitializationSettings initializationSettings =
      InitializationSettings(android: initializationSettingsAndroid);
  await flutterLocalNotificationsPlugin.initialize(initializationSettings);

  await DeepSeekService.loadApiKey();

  final SharedPreferences prefs = await SharedPreferences.getInstance();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => UserProvider(prefs)),
        ChangeNotifierProvider(create: (_) => StudyPlanProvider(prefs)),
        ChangeNotifierProvider(create: (_) => TestProvider(prefs)),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final userProvider = Provider.of<UserProvider>(context);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'تحضيرية',
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeProvider.themeMode,
      home: userProvider.isRegistered ? const HomePage() : const OnboardingPage(),
      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: child!,
        );
      },
    );
  }
}