// UI strings for Yeter, keyed by a flat dotted name. `en` is the source of truth
// and the fallback; `tr` is the primary audience (Turkish). Use {placeholder}
// tokens for interpolation and pass values via the second arg of t() (see i18n.js).
// Labels of Apple's own screens mirror the real iOS wording per language. The
// "ios26" keys follow https://support.apple.com/125068 (English and Turkish).

export const en = {
  'common.cancel': 'Cancel',
  'common.delete': 'Delete',
  'common.reset': 'Reset',
  'common.areYouSure': 'Are you sure?',

  'home.search': 'Search',
  'home.blocklistTab': 'Blocked',
  'home.allowlistTab': 'Allowed',
  'home.addWordTitle': 'Add Word',
  'home.addAllowWordTitle': 'Add Allowed Word',
  'home.wordAdded': "'{word}' added",
  'home.wordExists': "'{word}' already exists",
  'home.wordTooShort': 'Enter at least 2 characters',
  'home.addWordFailed': 'Failed to add word',
  'home.deleteWordConfirm': "Do you want to delete '{word}'?",
  'home.wordDeleted': "'{word}' deleted",
  'home.deleteWordFailed': 'Failed to delete word',
  'home.initFailed': 'Failed to initialize word list',
  'home.defaultsUpdated': 'Default list improved',
  'home.defaultsUpdatedDetail':
    'Removed because they also blocked normal messages: {words}',
  'home.testMessage': 'Test a message',
  'home.allowlistEmpty':
    'Add words here that should never be marked as spam — even if a blocked word or the AI matches.',

  'stats.label': 'spam blocked',
  'stats.subtitle': 'so far',
  'stats.wordsLabel': 'blocked words',
  'stats.wordsSubtitle':
    'and the AI filter, working while Yeter is on in Messages',
  'stats.aiFilter': 'AI filter',
  'stats.bySample': '{count} like the ones you taught',
  'stats.byKeyword': '{count} by keyword',
  'stats.byAI': '{count} by AI',
  'stats.reported': '{count} spam taught by you',
  'stats.resetConfirm': 'Reset the blocked counter back to zero?',

  'select.selected': 'Selected {count}',
  'select.deleteSelectedConfirm': 'Selected words will be deleted',
  'select.wordsDeleted': 'Selected words deleted',
  'select.deleteWordsFailed': 'Failed to delete words',
  'select.all': 'Select all',
  'select.close': 'Stop selecting',

  'welcome.howToSetup': 'How to Setup',
  'welcome.goToSettings': 'Go to Settings',
  'welcome.getStarted': 'Get Started',
  'welcome.welcomeTitle': 'Welcome to Yeter',
  'welcome.secSecure': 'Secure and Private',
  'welcome.secOpenSource': 'Open Source Project',
  'welcome.secCustomizable': 'Easy to Use and Customizable',
  'welcome.slide1Title': 'Go to Settings',
  'welcome.slide1Desc':
    'On your iPhone, go to the Settings app and scroll down, then tap on Messages to open its settings.',
  'welcome.slide2Title': 'Find Message Filtering',
  'welcome.slide2Desc':
    'Within the Messages settings, locate and tap on Unknown & Spam.',
  'welcome.slide3Title': 'Enable Yeter',
  'welcome.slide3Desc':
    "Toggle on the Filter Unknown Senders switch if it's not already enabled. In the SMS Filtering section, select Yeter.",
  'welcome.openMessages': 'Open Messages',
  'welcome.ios26Slide1Title': 'Open Messages',
  'welcome.ios26Slide1Desc':
    'Open the Messages app and tap the Filters button at the top of the list.',
  'welcome.ios26Slide2Title': 'Manage Filtering',
  'welcome.ios26Slide2Desc': 'Tap Manage Filtering, then Text Message Filter.',
  'welcome.ios26Slide3Title': 'Turn on Yeter',
  'welcome.ios26Slide3Desc':
    'Turn on Text Message Filter, then turn on Yeter in the list below it.',

  'tester.title': 'Test a message',
  'tester.intro':
    'Paste a message to see what Yeter would do with it, and correct it if it is wrong.',
  'tester.placeholder': 'Paste or type a message',
  'tester.check': 'Test',
  'tester.back': 'Back',
  'tester.junk': 'Would go to Junk',
  'tester.allow': 'Would be delivered',
  'tester.reasonAllowWord': "It contains your allowed word '{word}'.",
  'tester.reasonUserHam': 'It is like a message you marked as not spam.',
  'tester.reasonKeyword': "It contains the blocked word '{word}'.",
  'tester.reasonUserSpam': 'It is like a message you marked as spam.',
  'tester.reasonModel': 'The AI rates it {percent}% likely to be spam.',
  'tester.reasonNoneScore':
    'No word matched, and the AI rates it only {percent}% likely to be spam.',
  'tester.reasonNone': 'Nothing matched.',
  'tester.teachTitle': 'What is this message?',
  'tester.markSpam': 'Spam',
  'tester.markHam': 'Not spam',
  'tester.saved': 'Saved. Yeter will use it to judge similar messages.',
  'tester.samples': 'Messages taught: {count}',
  'tester.samplesEmpty': 'You have not taught Yeter any messages yet.',
  'tester.privacy':
    'Messages you teach stay on this iPhone unless you share them yourself.',
  'tester.share': 'Share',
  'tester.shareConfirm':
    'This shares the full text of the messages you taught. Continue only if they contain nothing private.',
  'tester.clear': 'Delete all',
  'tester.clearConfirm': 'All messages you taught Yeter will be deleted.',
  'tester.cleared': 'Taught messages deleted',
  'tester.failed': 'Something went wrong',
};

export const tr = {
  'common.cancel': 'İptal',
  'common.delete': 'Sil',
  'common.reset': 'Sıfırla',
  'common.areYouSure': 'Emin misiniz?',

  'home.search': 'Ara',
  'home.blocklistTab': 'Engellenenler',
  'home.allowlistTab': 'İzin Verilenler',
  'home.addWordTitle': 'Kelime Ekle',
  'home.addAllowWordTitle': 'İzin Verilen Kelime Ekle',
  'home.wordAdded': "'{word}' eklendi",
  'home.wordExists': "'{word}' zaten listede",
  'home.wordTooShort': 'En az 2 karakter gir',
  'home.addWordFailed': 'Kelime eklenemedi',
  'home.deleteWordConfirm': "'{word}' silinsin mi?",
  'home.wordDeleted': "'{word}' silindi",
  'home.deleteWordFailed': 'Kelime silinemedi',
  'home.initFailed': 'Kelime listesi yüklenemedi',
  'home.defaultsUpdated': 'Varsayılan liste iyileştirildi',
  'home.defaultsUpdatedDetail':
    'Normal mesajları da engelledikleri için kaldırıldı: {words}',
  'home.testMessage': 'Mesaj test et',
  'home.allowlistEmpty':
    'Buraya eklediğin kelimeler asla spam sayılmaz — engelli bir kelime ya da yapay zekâ eşleşse bile.',

  'stats.label': 'spam engellendi',
  'stats.subtitle': 'şimdiye kadar',
  'stats.wordsLabel': 'engelli kelime',
  'stats.wordsSubtitle':
    "ve yapay zekâ filtresi, Mesajlar'da Yeter açıkken çalışır",
  'stats.aiFilter': 'Yapay zekâ filtresi',
  'stats.bySample': '{count} öğrettiklerine benzer',
  'stats.byKeyword': '{count} kelimeyle',
  'stats.byAI': '{count} yapay zekâyla',
  'stats.reported': '{count} spam öğrettin',
  'stats.resetConfirm': 'Engelleme sayacı sıfırlansın mı?',

  'select.selected': '{count} seçili',
  'select.deleteSelectedConfirm': 'Seçili kelimeler silinecek',
  'select.wordsDeleted': 'Seçili kelimeler silindi',
  'select.deleteWordsFailed': 'Kelimeler silinemedi',
  'select.all': 'Tümünü seç',
  'select.close': 'Seçimi kapat',

  'welcome.howToSetup': 'Nasıl Kurulur',
  'welcome.goToSettings': 'Ayarlara Git',
  'welcome.getStarted': 'Başla',
  'welcome.welcomeTitle': "Yeter'e Hoş Geldin",
  'welcome.secSecure': 'Güvenli ve Gizli',
  'welcome.secOpenSource': 'Açık Kaynak Proje',
  'welcome.secCustomizable': 'Kolay ve Özelleştirilebilir',
  'welcome.slide1Title': 'Ayarlara Git',
  'welcome.slide1Desc':
    "iPhone'unda Ayarlar uygulamasını aç, aşağı kaydır ve ayarlarını açmak için Mesajlar'a dokun.",
  'welcome.slide2Title': 'Mesaj Filtrelemeyi Bul',
  'welcome.slide2Desc':
    "Mesajlar ayarlarında 'Bilinmeyen ve Önemsiz'i bul ve dokun.",
  'welcome.slide3Title': "Yeter'i Etkinleştir",
  'welcome.slide3Desc':
    "Açık değilse 'Bilinmeyen Gönderenleri Süz'ü aç. SMS Filtreleme bölümünde Yeter'i seç.",
  'welcome.openMessages': "Mesajlar'ı Aç",
  'welcome.ios26Slide1Title': "Mesajlar'ı Aç",
  'welcome.ios26Slide1Desc':
    "Mesajlar uygulamasını aç ve listenin üstündeki 'Filtreler' düğmesine dokun.",
  'welcome.ios26Slide2Title': 'Filtrelemeyi Yönet',
  'welcome.ios26Slide2Desc':
    "'Filtrelemeyi Yönet'e, ardından 'Mesaj Filtresi'ne dokun.",
  'welcome.ios26Slide3Title': "Yeter'i Aç",
  'welcome.ios26Slide3Desc':
    "'Mesaj Filtresi'ni aç, ardından altındaki listede Yeter'i aç.",

  'tester.title': 'Mesaj test et',
  'tester.intro':
    "Bir mesaj yapıştır, Yeter'in ne yapacağını gör, yanlışsa düzelt.",
  'tester.placeholder': 'Mesajı yapıştır veya yaz',
  'tester.check': 'Test et',
  'tester.back': 'Geri',
  'tester.junk': "Önemsiz'e düşer",
  'tester.allow': 'Normal şekilde gelir',
  'tester.reasonAllowWord': "İzin verdiğin '{word}' kelimesini içeriyor.",
  'tester.reasonUserHam': 'Spam değil diye işaretlediğin bir mesaja benziyor.',
  'tester.reasonKeyword': "Engellediğin '{word}' kelimesini içeriyor.",
  'tester.reasonUserSpam': 'Spam diye işaretlediğin bir mesaja benziyor.',
  'tester.reasonModel': 'Yapay zekâya göre spam olma ihtimali %{percent}.',
  'tester.reasonNoneScore':
    'Eşleşen kelime yok, yapay zekâya göre spam olma ihtimali yalnızca %{percent}.',
  'tester.reasonNone': 'Eşleşen bir şey yok.',
  'tester.teachTitle': 'Bu mesaj ne?',
  'tester.markSpam': 'Spam',
  'tester.markHam': 'Spam değil',
  'tester.saved': 'Kaydedildi. Yeter benzer mesajlarda bunu dikkate alacak.',
  'tester.samples': '{count} mesaj öğrettin',
  'tester.samplesEmpty': "Yeter'e henüz mesaj öğretmedin.",
  'tester.privacy':
    "Öğrettiğin mesajlar, sen paylaşmadıkça bu iPhone'da kalır.",
  'tester.share': 'Paylaş',
  'tester.shareConfirm':
    'Öğrettiğin mesajların tam metni paylaşılacak. Yalnızca özel bilgi içermiyorsa devam et.',
  'tester.clear': 'Tümünü sil',
  'tester.clearConfirm': "Yeter'e öğrettiğin tüm mesajlar silinecek.",
  'tester.cleared': 'Öğretilen mesajlar silindi',
  'tester.failed': 'Bir şeyler ters gitti',
};

export default { en, tr };
