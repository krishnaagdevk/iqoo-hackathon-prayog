import '../physics/checks.dart';

/// Every fixed sentence, as [English, Hindi]. A Hindi speaker should review these.
const _t = <String, List<String>>{
  'removed': [
    'One sentence was removed because it had an unmeasured number.',
    'एक वाक्य हटाया गया क्योंकि उसमें बिना मापी संख्या थी।',
  ],
  'basic': [
    'Basic mode: the AI model is not available, so fixed explanations are used.',
    'बेसिक मोड: AI मॉडल उपलब्ध नहीं है, इसलिए तय वाक्य इस्तेमाल होंगे।',
  ],
  'unsupported': [
    'I can do two experiments: the pendulum and the magnet.',
    'मैं दो प्रयोग कर सकता हूँ: लोलक और चुंबक।',
  ],
  'notHeard': [
    'I did not hear that. Please try again or use the buttons.',
    'सुनाई नहीं दिया। फिर से बोलें या बटन दबाएँ।',
  ],
  'setupPendulum': [
    'Hang the ball in front of the black card. Keep the phone upright and still.',
    'गेंद को काले कार्ड के सामने लटकाएँ। फ़ोन सीधा और स्थिर रखें।',
  ],
  'start': [
    'Pull the ball a little to one side, let go, then tap the screen.',
    'गेंद को थोड़ा एक ओर खींचकर छोड़ें, फिर स्क्रीन पर टैप करें।',
  ],
  'measuring': ['Measuring.', 'माप रहा हूँ।'],
  'done': ['Measurement done.', 'माप पूरा हुआ।'],
  'tryAgain': ['Try again', 'फिर कोशिश करें'],
  'longerSlower': ['The longer string took more time for each swing.', 'लंबी डोरी को हर दोलन में ज़्यादा समय लगा।'],
  'fieldFalls': [
    'The magnet field falls quickly as distance grows.',
    'दूरी बढ़ने पर चुंबक का क्षेत्र तेज़ी से घटता है।',
  ],
  'moveLeft': ['Move the phone a little left.', 'फ़ोन थोड़ा बाईं ओर करें।'],
  'moveRight': ['Move the phone a little right.', 'फ़ोन थोड़ा दाईं ओर करें।'],
  'bobNotFound': ['I cannot see the ball.', 'गेंद दिखाई नहीं दे रही।'],
  'tooDark': ['It is too dark. Add more light on the ball.', 'रोशनी कम है। गेंद पर और रोशनी डालें।'],
  'phoneTilted': ['The phone is tilted. Make it straight.', 'फ़ोन टेढ़ा है। उसे सीधा करें।'],
  'swingTooWide': ['The swing was too wide. Pull the ball less.', 'दोलन बहुत बड़ा था। गेंद को कम खींचें।'],
  'offCentre': ['The ball is not in the middle.', 'गेंद बीच में नहीं है।'],
  'bobLost': ['I lost the ball during the run.', 'माप के दौरान गेंद ओझल हो गई।'],
  'tooFewPeriods': ['I need at least 10 full swings.', 'कम से कम 10 पूरे दोलन चाहिए।'],
  'lengthLooksWrong': [
    'Check the string length. The typed length does not fit this swing.',
    'डोरी की लंबाई जाँचें। लिखी लंबाई इस दोलन से मेल नहीं खाती।',
  ],
  'needBaseline': ['First measure the baseline with the magnet far away.', 'पहले चुंबक को दूर रखकर आधार माप लें।'],
  'tooClose': ['Keep the magnet at least 5 cm from the phone.', 'चुंबक को फ़ोन से कम से कम 5 cm दूर रखें।'],
  'weakField': ['The field is too weak here. Move the magnet closer.', 'यहाँ क्षेत्र बहुत कमज़ोर है। चुंबक पास लाएँ।'],
  'redo': [
    'The background field changed or there are too few readings. Please measure again.',
    'पृष्ठभूमि क्षेत्र बदल गया या माप कम हैं। कृपया दोबारा मापें।',
  ],
  'noCamera': ['Camera permission is needed to measure the pendulum.', 'लोलक मापने के लिए कैमरा अनुमति चाहिए।'],
  'saved': ['Record saved.', 'रिकॉर्ड सहेज लिया।'],
};

String tr(String key, String lang) => _t[key]![lang == 'hi' ? 1 : 0];
String issueText(SetupIssue i, String lang) => tr(i.name, lang);

String pendulumResult({
  required double g,
  required double sigma,
  required double period,
  required double lengthCm,
  required String lang,
}) => lang == 'hi'
    ? '${lengthCm.round()} cm डोरी का आवर्तकाल ${period.toStringAsFixed(2)} s है और g = ${g.toStringAsFixed(2)} ± ${sigma.toStringAsFixed(2)} m/s²।'
    : 'With a ${lengthCm.round()} cm string the period is ${period.toStringAsFixed(2)} s and g = ${g.toStringAsFixed(2)} ± ${sigma.toStringAsFixed(2)} m/s².';

String magnetResult({required double exponent, required double sigma, required String lang}) => lang == 'hi'
    ? 'क्षेत्र दूरी की घात ${exponent.toStringAsFixed(2)} ± ${sigma.toStringAsFixed(2)} के अनुसार बदलता है।'
    : 'The field changes as distance to the power ${exponent.toStringAsFixed(2)} ± ${sigma.toStringAsFixed(2)}.';
