import '../physics/checks.dart';

/// Every fixed sentence, as [English, Hindi]. A Hindi speaker should review these.
const _t = <String, List<String>>{
  'removed': [
    'One sentence was removed because it had an unmeasured number.',
    'एक वाक्य हटाया गया क्योंकि उसमें बिना मापी संख्या थी।',
  ],
  'ai_notSetUp': [
    'The AI is not set up. Measuring still works, with fixed explanations.',
    'AI सेट नहीं है। माप फिर भी होगा, तय वाक्यों के साथ।',
  ],
  'ai_offline': [
    'No internet. Measuring still works, with fixed explanations.',
    'इंटरनेट नहीं है। माप फिर भी होगा, तय वाक्यों के साथ।',
  ],
  'ai_badKey': [
    'The AI key was refused. Check LLM_API_KEY in the .env file.',
    'AI की कुंजी स्वीकार नहीं हुई। .env फ़ाइल में LLM_API_KEY जाँचें।',
  ],
  'ai_badModel': [
    'The AI model was not found. Check MODEL_ID in the .env file.',
    'AI मॉडल नहीं मिला। .env फ़ाइल में MODEL_ID जाँचें।',
  ],
  'ai_limit': [
    'The AI limit is used up for now. Using fixed explanations.',
    'AI की सीमा अभी पूरी हो गई है। तय वाक्य इस्तेमाल हो रहे हैं।',
  ],
  'ai_failed': [
    'The AI did not answer. Using fixed explanations.',
    'AI ने जवाब नहीं दिया। तय वाक्य इस्तेमाल हो रहे हैं।',
  ],
  'aiNotice': [
    'Your question and the measured numbers are sent to Google Gemini. Camera and voice stay on the phone.',
    'आपका सवाल और मापी संख्याएँ Google Gemini को भेजी जाती हैं। कैमरा और आवाज़ फ़ोन में ही रहते हैं।',
  ],
  'repeatRun': ['Let us repeat the last length to be sure.', 'पक्का करने के लिए आख़िरी लंबाई दोबारा मापें।'],
  'disagree': [
    'The runs do not agree, so I will not average them.',
    'दोनों माप आपस में मेल नहीं खाते, इसलिए औसत नहीं लूँगा।',
  ],
  'rulerMain': [
    'Most of the uncertainty comes from measuring the string.',
    'ज़्यादातर अनिश्चितता डोरी की लंबाई नापने से आती है।',
  ],
  'timingMain': ['Most of the uncertainty comes from timing.', 'ज़्यादातर अनिश्चितता समय मापने से आती है।'],
  'replayBanner': [
    'REPLAY: recorded earlier, not live.',
    'रीप्ले: पहले से रिकॉर्ड किया हुआ, लाइव नहीं।',
  ],
  'replayButton': ['Replay a recorded run', 'रिकॉर्ड किया रन दोबारा देखें'],
  'calibrate': ['Calibrate colour', 'रंग कैलिब्रेट करें'],
  'pdfTitle': ['Prayog practical record', 'प्रयोग प्रैक्टिकल रिकॉर्ड'],
  'pdfDate': ['Date', 'दिनांक'],
  'pdfAim': ['Aim', 'उद्देश्य'],
  'pdfQuestion': ['Question', 'प्रश्न'],
  'pdfMethod': ['Method', 'विधि'],
  'pdfRuns': ['Observations (length, period, g)', 'प्रेक्षण (लंबाई, आवर्तकाल, g)'],
  'pdfResult': ['Result', 'परिणाम'],
  'pdfConclusion': ['Conclusion', 'निष्कर्ष'],
  'pdfAi': ['AI use', 'AI का उपयोग'],
  'pdfModel': ['AI model', 'AI मॉडल'],
  'noModel': ['none (fixed sentences)', 'कोई नहीं (तय वाक्य)'],
  'aimPendulum': [
    'To find g with a simple pendulum and to see how the period depends on the string length.',
    'सरल लोलक से g ज्ञात करना और देखना कि आवर्तकाल डोरी की लंबाई पर कैसे निर्भर करता है।',
  ],
  'methodPendulum': [
    'A ball on a string swings in front of the phone camera. The phone times 10 or more swings. T = 2π√(L/g) gives g.',
    'डोरी पर लटकी गेंद फ़ोन के कैमरे के सामने झूलती है। फ़ोन 10 या अधिक दोलनों का समय मापता है। T = 2π√(L/g) से g मिलता है।',
  ],
  'aimMagnet': [
    'To find how the magnetic field of a magnet falls with distance.',
    'यह जानना कि चुंबक का क्षेत्र दूरी के साथ कैसे घटता है।',
  ],
  'methodMagnet': [
    'The phone magnetometer reads the field at several distances. The earth field is subtracted and a power law is fitted.',
    'फ़ोन का मैग्नेटोमीटर कई दूरियों पर क्षेत्र पढ़ता है। पृथ्वी का क्षेत्र घटाकर घात-नियम फ़िट किया जाता है।',
  ],
  'labelAi': ['AI', 'AI'],
  'labelMeasured': ['Measured', 'मापा हुआ'],
  'askHint': ['Ask about this result', 'इस नतीजे के बारे में पूछें'],
  'askVoice': ['Ask by voice', 'बोलकर पूछें'],
  'tooHot': [
    'The phone is too hot. Let it cool before measuring.',
    'फ़ोन बहुत गर्म है। मापने से पहले उसे ठंडा होने दें।',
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

String aiSummaryText(int shown, int blocked, String lang) => lang == 'hi'
    ? 'दिखाए गए AI वाक्य: $shown। रोके गए: $blocked।'
    : 'AI sentences shown: $shown. Blocked: $blocked.';

String useLength(double cm, String lang) =>
    lang == 'hi' ? '${cm.round()} cm की डोरी लटकाएँ।' : 'Hang the ${cm.round()} cm string.';

String meanResult({required double g, required double sigma, required String lang}) => lang == 'hi'
    ? 'औसत g = ${g.toStringAsFixed(2)} ± ${sigma.toStringAsFixed(2)} m/s²।'
    : 'The average g = ${g.toStringAsFixed(2)} ± ${sigma.toStringAsFixed(2)} m/s².';

String magnetResult({required double exponent, required double sigma, required String lang}) => lang == 'hi'
    ? 'क्षेत्र दूरी की घात ${exponent.toStringAsFixed(2)} ± ${sigma.toStringAsFixed(2)} के अनुसार बदलता है।'
    : 'The field changes as distance to the power ${exponent.toStringAsFixed(2)} ± ${sigma.toStringAsFixed(2)}.';
