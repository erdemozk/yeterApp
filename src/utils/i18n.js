import { NativeModules, Platform } from 'react-native';
import translations from './strings';

// Resolve the device language once at startup, dependency-free. On iOS the
// locale lives in SettingsManager (AppleLocale / AppleLanguages); on Android it
// comes from I18nManager. Anything starting with "tr" → Turkish, else English.
const resolveLocale = () => {
  try {
    if (Platform.OS === 'ios') {
      const settings = NativeModules.SettingsManager?.settings;
      const tag =
        settings?.AppleLocale ||
        (Array.isArray(settings?.AppleLanguages) && settings.AppleLanguages[0]);
      if (typeof tag === 'string' && tag.toLowerCase().startsWith('tr')) {
        return 'tr';
      }
    } else {
      const tag = NativeModules.I18nManager?.localeIdentifier;
      if (typeof tag === 'string' && tag.toLowerCase().startsWith('tr')) {
        return 'tr';
      }
    }
  } catch (e) {
    // fall through to default
  }
  return 'en';
};

export const locale = resolveLocale();

// t('home.wordAdded', { word: 'bahis' }) -> "'bahis' eklendi"
// Falls back to English, then to the raw key, so a missing translation is never fatal.
export const t = (key, params) => {
  const table = translations[locale] || translations.en;
  let str = table[key] ?? translations.en[key] ?? key;
  if (params) {
    Object.keys(params).forEach(name => {
      str = str.split(`{${name}}`).join(String(params[name]));
    });
  }
  return str;
};
