import '../physics/checks.dart';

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
  'ai_slow': [
    'The AI is taking too long. Using fixed explanations.',
    'AI बहुत देर लगा रहा है। तय वाक्य इस्तेमाल हो रहे हैं।',
  ],
  'calibrated': ['Ball colour saved.', 'गेंद का रंग सहेज लिया।'],
  'calibrateFail': [
    "I can't find a clear coloured ball in the middle. Hold the ball in front of the camera on a plain background.",
    'बीच में साफ़ रंग की गेंद नहीं दिख रही। गेंद को सादी पृष्ठभूमि पर कैमरे के सामने रखें।',
  ],
  'recordingSaved': ['Recording saved:', 'रिकॉर्डिंग सहेजी:'],
  'recordingNone': [
    'Nothing to save yet. Finish a run first.',
    'अभी सहेजने को कुछ नहीं है। पहले एक माप पूरा करें।',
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
  'aiNotice': ['', ''],
  'repeatRun': [
    'Let us repeat the last length to be sure.',
    'पक्का करने के लिए आख़िरी लंबाई दोबारा मापें।',
  ],
  'disagree': [
    'The runs do not agree, so I will not average them.',
    'दोनों माप आपस में मेल नहीं खाते, इसलिए औसत नहीं लूँगा।',
  ],
  'rulerMain': [
    'Most of the uncertainty comes from measuring the string.',
    'ज़्यादातर अनिश्चितता डोरी की लंबाई नापने से आती है।',
  ],
  'timingMain': [
    'Most of the uncertainty comes from timing.',
    'ज़्यादातर अनिश्चितता समय मापने से आती है।',
  ],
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
  'pdfRuns': [
    'Observations (length, period, g)',
    'प्रेक्षण (लंबाई, आवर्तकाल, g)',
  ],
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
  'purpose': [
    'Your phone is the physics lab. Ask a question or pick an experiment.',
    'आपका फ़ोन ही भौतिकी की प्रयोगशाला है। सवाल पूछें या प्रयोग चुनें।',
  ],
  'questionHint': ['Or type a question', 'या अपना सवाल लिखें'],
  'chatHint': ['Ask anything', 'कुछ भी पूछें'],
  'chatTip': ['Ask Prayog', 'Prayog से पूछें'],
  'chatSend': ['Send', 'भेजें'],
  'cardPendulum': ['Pendulum', 'लोलक'],
  'cardEyesFree': ['Pendulum without looking', 'बिना देखे लोलक'],
  'cardMagnet': ['Magnet', 'चुंबक'],
  'cardRecords': ['Records', 'रिकॉर्ड'],
  'recordsTitle': ['Records', 'रिकॉर्ड'],
  'shareTip': ['Share PDF', 'PDF साझा करें'],
  'noRecords': ['No records yet', 'अभी कोई रिकॉर्ड नहीं'],
  'langSwitch': ['Language', 'भाषा'],
  'titlePendulum': ['Pendulum', 'लोलक'],
  'titleEyesFree': ['Pendulum without looking', 'बिना देखे लोलक'],
  'titleReplay': ['Replay', 'रीप्ले'],
  'titleMagnet': ['Magnet', 'चुंबक'],
  'auditTip': ['Audit log', 'ऑडिट लॉग'],
  'lengthLabel': [
    'String length, pivot to ball centre (cm)',
    'डोरी की लंबाई, धुरी से गेंद के केंद्र तक (cm)',
  ],
  'lengthError': [
    'Enter a length from 10 to 150 cm',
    '10 से 150 cm के बीच लंबाई लिखें',
  ],
  'ballLabel': ['Ball diameter (cm)', 'गेंद का व्यास (cm)'],
  'ballError': ['Enter a size from 1 to 8 cm', '1 से 8 cm के बीच आकार लिखें'],
  'calibrateLong': [
    'Calibrate colour (ball in the middle)',
    'रंग कैलिब्रेट करें (गेंद बीच में)',
  ],
  'startBtn': ['Start', 'शुरू करें'],
  'saveReplayDebug': ['Save replay (debug)', 'रीप्ले सहेजें (डीबग)'],
  'baselineBtn': ['Take baseline', 'आधार माप लें'],
  'measureBtn': ['Measure', 'मापें'],
  'fitBtn': ['Fit', 'फ़िट करें'],
  'magnetStep1': [
    'Slide the magnet along the phone edge. Where the number peaks, stick tape and measure from there.',
    'चुंबक को फ़ोन के किनारे पर सरकाएँ। जहाँ संख्या सबसे अधिक हो वहाँ टेप लगाएँ और वहीं से नापें।',
  ],
  'magnetStep2': [
    'Move the magnet over 50 cm away, tape the phone down and take the baseline.',
    'चुंबक को 50 cm से अधिक दूर ले जाएँ, फ़ोन को टेप से टिकाएँ और आधार माप लें।',
  ],
  'magnetStep3': [
    'Place the magnet at each distance, pointing at the tape.',
    'चुंबक को हर दूरी पर रखें, टेप की ओर इशारा करते हुए।',
  ],
  'magnetStep4': [
    'Move it far away again and press Fit.',
    'उसे फिर दूर ले जाएँ और फ़िट करें दबाएँ।',
  ],
  'resultTitle': ['Result', 'परिणाम'],
  'resultMagnet': [
    'Field changes with distance to this power.',
    'क्षेत्र दूरी की इस घात के अनुसार बदलता है।',
  ],
  'axisTime': ['time', 'समय'],
  'axisPosition': ['ball position (px)', 'गेंद की स्थिति (px)'],
  'axisDistance': ['distance (cm)', 'दूरी (cm)'],
  'axisField': ['field (µT)', 'क्षेत्र (µT)'],
  'auditTitle': ['Audit log', 'ऑडिट लॉग'],
  'firewallHint': [
    'Test the firewall: type a sentence with a number',
    'फ़ायरवॉल जाँचें: संख्या वाला वाक्य लिखें',
  ],
  'testAllowed': ['TEST: allowed', 'जाँच: अनुमत'],
  'testBlocked': ['TEST: blocked', 'जाँच: रोका गया'],
  'measuredNumbers': ['Measured numbers', 'मापी संख्याएँ'],
  'listening': ['Listening... speak now', 'सुन रहा हूँ... अब बोलिए'],
  'tapToStop': ['Tap to stop', 'रोकने के लिए दबाएँ'],
  'voice_noPermission': [
    'Microphone permission is off. Allow it for Prayog in the phone Settings, or type your question.',
    'माइक्रोफ़ोन की अनुमति बंद है। फ़ोन की सेटिंग में Prayog को अनुमति दें, या अपना सवाल लिखें।',
  ],
  'voice_noLanguagePack': [
    'The offline voice pack for this language is missing. Download it below, or type your question.',
    'इस भाषा का ऑफ़लाइन आवाज़ पैक नहीं है। नीचे से डाउनलोड करें, या अपना सवाल लिखें।',
  ],
  'voice_notAvailable': [
    'Voice input is not available on this phone. Type your question.',
    'इस फ़ोन पर आवाज़ से इनपुट उपलब्ध नहीं है। अपना सवाल लिखें।',
  ],
  'voice_failed': [
    'Voice input stopped working. Try again, or type your question.',
    'आवाज़ से इनपुट रुक गया। फिर कोशिश करें, या अपना सवाल लिखें।',
  ],
  'voiceDownload': ['Download offline voice', 'ऑफ़लाइन आवाज़ पैक डाउनलोड करें'],
  'voiceOnlineBtn': [
    'Use online voice (Google hears the audio)',
    'ऑनलाइन आवाज़ इस्तेमाल करें (Google आपकी आवाज़ सुनेगा)',
  ],
  'voiceDownloading': [
    'Downloading the voice pack...',
    'आवाज़ पैक डाउनलोड हो रहा है...',
  ],
  'voicePackReady': [
    'Voice pack ready. Tap the microphone.',
    'आवाज़ पैक तैयार है। माइक्रोफ़ोन दबाएँ।',
  ],
  'voicePackScheduled': [
    'Android will finish downloading the voice pack soon. Try again in a minute.',
    'Android जल्द ही आवाज़ पैक डाउनलोड कर लेगा। एक मिनट बाद फिर कोशिश करें।',
  ],
  'voicePackFailed': [
    'The voice pack could not be downloaded. Check the internet, or type your question.',
    'आवाज़ पैक डाउनलोड नहीं हो सका। इंटरनेट जाँचें, या अपना सवाल लिखें।',
  ],
  'voiceOnlineNotice': [
    'Online voice is on: Google hears the audio of your questions.',
    'ऑनलाइन आवाज़ चालू है: Google आपके सवालों की आवाज़ सुनता है।',
  ],
  'recordTitlePendulum': ['Simple pendulum', 'सरल लोलक'],
  'recordTitleMagnet': ['Magnet field', 'चुंबक का क्षेत्र'],
  'pdfRunsMagnet': [
    'Observations (distance, field)',
    'प्रेक्षण (दूरी, क्षेत्र)',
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
    'I can only run the pendulum and the magnet experiments. For other questions, set up the AI in the app settings.',
    'मैं सिर्फ़ लोलक और चुंबक के प्रयोग कर सकता हूँ। दूसरे सवालों के लिए AI सेट करें।',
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
  'longerSlower': [
    'The longer string took more time for each swing.',
    'लंबी डोरी को हर दोलन में ज़्यादा समय लगा।',
  ],
  'fieldFalls': [
    'The magnet field falls quickly as distance grows.',
    'दूरी बढ़ने पर चुंबक का क्षेत्र तेज़ी से घटता है।',
  ],
  'moveLeft': ['Move the phone a little left.', 'फ़ोन थोड़ा बाईं ओर करें।'],
  'moveRight': ['Move the phone a little right.', 'फ़ोन थोड़ा दाईं ओर करें।'],
  'bobNotFound': ['I cannot see the ball.', 'गेंद दिखाई नहीं दे रही।'],
  'tooDark': [
    'It is too dark. Add more light on the ball.',
    'रोशनी कम है। गेंद पर और रोशनी डालें।',
  ],
  'phoneTilted': [
    'The phone is tilted. Make it straight.',
    'फ़ोन टेढ़ा है। उसे सीधा करें।',
  ],
  'swingTooWide': [
    'The swing was too wide. Pull the ball less.',
    'दोलन बहुत बड़ा था। गेंद को कम खींचें।',
  ],
  'offCentre': ['The ball is not in the middle.', 'गेंद बीच में नहीं है।'],
  'bobLost': [
    'I lost the ball during the run.',
    'माप के दौरान गेंद ओझल हो गई।',
  ],
  'tooFewPeriods': [
    'I need at least 10 full swings.',
    'कम से कम 10 पूरे दोलन चाहिए।',
  ],
  'lengthLooksWrong': [
    'Check the string length. The typed length does not fit this swing.',
    'डोरी की लंबाई जाँचें। लिखी लंबाई इस दोलन से मेल नहीं खाती।',
  ],
  'needBaseline': [
    'First measure the baseline with the magnet far away.',
    'पहले चुंबक को दूर रखकर आधार माप लें।',
  ],
  'tooClose': [
    'Keep the magnet at least 5 cm from the phone.',
    'चुंबक को फ़ोन से कम से कम 5 cm दूर रखें।',
  ],
  'weakField': [
    'The field is too weak here. Move the magnet closer.',
    'यहाँ क्षेत्र बहुत कमज़ोर है। चुंबक पास लाएँ।',
  ],
  'redo': [
    'The background field changed or there are too few readings. Please measure again.',
    'पृष्ठभूमि क्षेत्र बदल गया या माप कम हैं। कृपया दोबारा मापें।',
  ],
  'noCamera': [
    'Camera permission is needed to measure the pendulum.',
    'लोलक मापने के लिए कैमरा अनुमति चाहिए।',
  ],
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

String runOf(int n, int total, String lang) =>
    lang == 'hi' ? 'माप $n / $total' : 'Run $n of $total';

String baselineNoise(double ut, String lang) => lang == 'hi'
    ? 'आधार का शोर ${ut.toStringAsFixed(2)} µT'
    : 'Baseline noise ${ut.toStringAsFixed(2)} µT';

String aiOnline(String name, String lang) =>
    lang == 'hi' ? 'AI: $name' : 'AI: $name ';

String aiSummaryText(int shown, int blocked, String lang) => lang == 'hi'
    ? 'दिखाए गए AI वाक्य: $shown। रोके गए: $blocked।'
    : 'AI sentences shown: $shown. Blocked: $blocked.';

const _labels = <String, List<String>>{
  'string length': ['string length', 'डोरी की लंबाई'],
  'period': ['period', 'आवर्तकाल'],
  'g': ['g', 'g'],
  'uncertainty in g': ['uncertainty in g', 'g की अनिश्चितता'],
  'average g': ['average g', 'औसत g'],
  'uncertainty in average g': [
    'uncertainty in average g',
    'औसत g की अनिश्चितता',
  ],
  'exponent of T against L': [
    'exponent of T against L',
    'T का L के सापेक्ष घातांक',
  ],
  'exponent of field against distance': [
    'exponent of field against distance',
    'क्षेत्र का दूरी के सापेक्ष घातांक',
  ],
  'uncertainty in exponent': [
    'uncertainty in exponent',
    'घातांक की अनिश्चितता',
  ],
  'distance': ['distance', 'दूरी'],
};

String ledgerLabel(String label, String lang) {
  final i = lang == 'hi' ? 1 : 0;
  final fixed = _labels[label];
  if (fixed != null) return fixed[i];
  final m = RegExp(r'^field at (\d+) cm$').firstMatch(label);
  if (m != null) return i == 1 ? '${m[1]} cm पर क्षेत्र' : label;
  return label;
}

String sourceLabel(String source, String lang) {
  final m = RegExp(r'^run(\d+)$').firstMatch(source);
  if (m != null) return lang == 'hi' ? 'माप ${m[1]}' : 'run ${m[1]}';
  return switch (source) {
    'fit' => lang == 'hi' ? 'फ़िट' : 'fit',
    'magnet' => lang == 'hi' ? 'चुंबक' : 'magnet',
    _ => source,
  };
}

String useLength(double cm, String lang) => lang == 'hi'
    ? '${cm.round()} cm की डोरी लटकाएँ।'
    : 'Hang the ${cm.round()} cm string.';

String meanResult({
  required double g,
  required double sigma,
  required String lang,
}) => lang == 'hi'
    ? 'औसत g = ${g.toStringAsFixed(2)} ± ${sigma.toStringAsFixed(2)} m/s²।'
    : 'The average g = ${g.toStringAsFixed(2)} ± ${sigma.toStringAsFixed(2)} m/s².';

String magnetResult({
  required double exponent,
  required double sigma,
  required String lang,
}) => lang == 'hi'
    ? 'क्षेत्र दूरी की घात ${exponent.toStringAsFixed(2)} ± ${sigma.toStringAsFixed(2)} के अनुसार बदलता है।'
    : 'The field changes as distance to the power ${exponent.toStringAsFixed(2)} ± ${sigma.toStringAsFixed(2)}.';
