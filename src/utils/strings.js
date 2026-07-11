// UI strings for Yeter, keyed by a flat dotted name. `en` is the source of truth
// and the fallback; `tr` is the primary audience (Turkish). Use {placeholder}
// tokens for interpolation and pass values via the second arg of t() (see i18n.js).
// Apple Settings labels in the onboarding copy mirror the real iOS wording per
// language ("Unknown & Spam" / "Bilinmeyen ve Önemsiz").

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
  'home.addWordFailed': 'Failed to add word',
  'home.deleteWordConfirm': "Do you want to delete '{word}'?",
  'home.wordDeleted': "'{word}' deleted",
  'home.deleteWordFailed': 'Failed to delete word',
  'home.initFailed': 'Failed to initialize word list',
  'home.allowlistEmpty':
    'Add words here that should never be marked as spam — even if a blocked word or the AI matches.',

  'stats.label': 'spam blocked',
  'stats.subtitle': 'since you installed Yeter',
  'stats.byKeyword': '{count} by keyword',
  'stats.byAI': '{count} by AI',
  'stats.reported': '{count} reported by you',
  'stats.resetConfirm': 'Reset the blocked counter back to zero?',

  'select.selected': 'Selected {count}',
  'select.deleteSelectedConfirm': 'Selected words will be deleted',
  'select.wordsDeleted': 'Selected words deleted',
  'select.deleteWordsFailed': 'Failed to delete words',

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
  'home.addWordFailed': 'Kelime eklenemedi',
  'home.deleteWordConfirm': "'{word}' silinsin mi?",
  'home.wordDeleted': "'{word}' silindi",
  'home.deleteWordFailed': 'Kelime silinemedi',
  'home.initFailed': 'Kelime listesi yüklenemedi',
  'home.allowlistEmpty':
    'Buraya eklediğin kelimeler asla spam sayılmaz — engelli bir kelime ya da yapay zekâ eşleşse bile.',

  'stats.label': 'spam engellendi',
  'stats.subtitle': "Yeter'i kurduğundan beri",
  'stats.byKeyword': '{count} kelimeyle',
  'stats.byAI': '{count} yapay zekâyla',
  'stats.reported': '{count} senin bildirdiğin',
  'stats.resetConfirm': 'Engelleme sayacı sıfırlansın mı?',

  'select.selected': '{count} seçili',
  'select.deleteSelectedConfirm': 'Seçili kelimeler silinecek',
  'select.wordsDeleted': 'Seçili kelimeler silindi',
  'select.deleteWordsFailed': 'Kelimeler silinemedi',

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
};

export default { en, tr };
