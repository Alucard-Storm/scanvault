import 'package:intl/intl.dart';

/// Service to analyze text and offer smart suggestions for naming and categorization
class SmartNamingService {
  SmartNamingService._();

  /// Analyze text to suggest a document name and folder category
  static SmartSuggestion analyzeContent(String text) {
    String? suggestedName;
    String? suggestedCategory;

    // 1. Detect Document Type & Category (Multilingual: English + 10 Indian regional languages)
    final lowerText = text.toLowerCase();
    
    if (_containsAny(lowerText, [
      'invoice', 'bill', 'total', 'amount due', 'payment', 'tax invoice', 'gst', 'gstin',
      'बिल', 'चालान', 'देय राशि', 'भुगतान', 'कर चालान',
      'বিল', 'মোট টাকা', 'পেমেন্ট',
      'விலைப்பட்டியல்', 'பில்', 'வரி',
      'బిల్లు', 'చెల్లింపు', 'మొత్తం',
      'બિલ', 'ચલણ', 'ચૂકવણી',
      'ಬಿಲ್ಲು', 'ಪಾವತಿ',
      'ബില്ല്', 'തുക',
      'ਬਿੱਲ', 'ਭੁਗਤਾਨ',
    ])) {
      suggestedName = 'Invoice';
      suggestedCategory = 'Financial';
    } else if (_containsAny(lowerText, [
      'receipt', 'transaction', 'cash receipt',
      'रसीद', 'पावती', 'രസീത്', 'రసీదు', 'ரசீது', 'പാവതി', 'ਰਸੀਦ', 'ચુકવણી રસીદ',
    ])) {
      suggestedName = 'Receipt';
      suggestedCategory = 'Financial';
    } else if (_containsAny(lowerText, [
      'contract', 'agreement', 'nda', 'memorandum', 'affidavit', 'deed',
      'करार', 'इकरारनामा', 'अनुबंध', 'शपथ पत्र', 'प्रतिज्ञापत्र',
      'চুক্তি', 'চুক্তিনামা', 'হলফনামা',
      'ஒப்பந்தம்', 'பத்திரம்', 'உறுதிமொழி',
      'ఒప్పందం', 'ఒడంబడిక', 'ప్రమాణపత్రం',
      'કરાર', 'બાંહેધરી પત્રક',
      'ಒಪ್ಪಂದ', 'ಕರಾರು ಪತ್ರ',
      'കരാർ', 'സത്യവാങ്മൂലം',
      'ਇਕਰਾਰਨਾਮਾ', 'ਹਲਫ਼ਨਾਮਾ',
    ])) {
      suggestedName = 'Contract';
      suggestedCategory = 'Legal';
    } else if (_containsAny(lowerText, [
      'prescription', 'medical report', 'diagnosis', 'patient', 'hospital', 'clinic', 'doctor', 'rx',
      'प्रिस्क्रिप्शन', 'चिकित्सा', 'नुस्खा', 'औषध', 'रुग्ण', 'हॉस्पिटल',
      'প্রেসক্রিপশন', 'রোগী', 'হাসপাতাল',
      'மருத்துவ அறிக்கை', 'மருந்துச்சீட்டு', 'நோயாளி', 'மருத்துவமனை',
      'వైద్య నివేదిక', 'రోగి', 'మందుల చీటి',
      'પ્રિસ્ક્રિપ્શન', 'તબીબી અહેવાલ', 'દર્દી',
      'ವೈದ್ಯಕೀಯ ವರದಿ', 'ಔಷಧಿ ಚೀಟಿ', 'ರೋಗಿ',
      'ചികിത്സാ രേഖ', 'രോഗി', 'മരുന്ന് കുറിപ്പ്',
      'ਦਵਾਈ ਪਰਚੀ', 'ਮੈਡੀਕਲ ਰਿਪੋਰਟ', 'ਮਰੀਜ਼',
    ])) {
      suggestedName = 'Medical Record';
      suggestedCategory = 'Medical';
    } else if (_containsAny(lowerText, [
      'passport', 'identity card', 'driver license', 'license', 'aadhaar', 'pan card', 'voter id',
      'पहचान पत्र', 'आधार', 'ओळखपत्र', 'ड्राइविंग लाइसेंस', 'मतदाता पहचान',
      'পরিচয়পত্র', 'আধার', 'ভোটার আইডি',
      'அடையாள அட்டை', 'ஆதார்', 'ஓட்டுநர் உரிமம்',
      'గుర్తింపు కార్డు', 'ఆధార్', 'డ్రైవింగ్ లైసెన్స్',
      'ઓળખપત્ર', 'આધાર કાર્ડ', 'ચૂંટણી કાર્ડ',
      'ಗುರುತಿನ ಚೀಟಿ', 'ಆಧಾರ್', 'ಚಾಲನಾ ಪರವಾನಗಿ',
      'തിരിച്ചറിയൽ കാർഡ്',
      'ਪਛਾਣ ਪੱਤਰ',
    ])) {
      suggestedName = 'ID Card';
      suggestedCategory = 'Personal';
    }

    // 2. Extract Date
    final date = _extractDate(text);
    if (date != null && suggestedName != null) {
      final formattedDate = DateFormat('yyyy-MM-dd').format(date);
      suggestedName = '$suggestedName $formattedDate';
    }

    return SmartSuggestion(
      name: suggestedName,
      category: suggestedCategory,
    );
  }

  static bool _containsAny(String text, List<String> keywords) {
    for (final keyword in keywords) {
      if (text.contains(keyword)) return true;
    }
    return false;
  }

  static DateTime? _extractDate(String text) {
    // Basic date patterns: YYYY-MM-DD, DD/MM/YYYY, MM/DD/YYYY, DD-MM-YYYY
    // This is a simplified regex approach.
    final datePatterns = [
      RegExp(r'\b\d{4}-\d{2}-\d{2}\b'), // YYYY-MM-DD
      RegExp(r'\b\d{2}/\d{2}/\d{4}\b'), // DD/MM/YYYY or MM/DD/YYYY
      RegExp(r'\b\d{2}-\d{2}-\d{4}\b'), // DD-MM-YYYY
      RegExp(r'\b\d{1,2}\s(?:Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)[a-z]*\s\d{4}\b', caseSensitive: false), // 12 Jan 2023
    ];

    for (final regex in datePatterns) {
      final match = regex.firstMatch(text);
      if (match != null) {
        try {
          String dateStr = match.group(0)!;
          // Normalize and parse based on assumed formats (naive approach)
          // Ideally use a more robust date parser or attempt multiple formats
          
          if (dateStr.contains('-')) {
             if (dateStr.length == 10 && dateStr[4] == '-') {
                return DateTime.parse(dateStr); // YYYY-MM-DD
             }
             // Handle DD-MM-YYYY -> naive flip
             final parts = dateStr.split('-');
             if (parts.length == 3 && parts[2].length == 4) {
               return DateTime(int.parse(parts[2]), int.parse(parts[1]), int.parse(parts[0]));
             }
          } else if (dateStr.contains('/')) {
             final parts = dateStr.split('/');
             if (parts.length == 3 && parts[2].length == 4) {
               // Ambiguous between DD/MM and MM/DD. Defaulting to DD/MM/YYYY for international context
               return DateTime(int.parse(parts[2]), int.parse(parts[1]), int.parse(parts[0]));
             }
          } else {
             // Text format like "12 Jan 2023"
             return DateFormat("d MMM yyyy").parse(dateStr);
          }
        } catch (e) {
          // Date parse failed, continue
        }
      }
    }
    return null;
  }
}

class SmartSuggestion {
  final String? name;
  final String? category;

  SmartSuggestion({this.name, this.category});
}
