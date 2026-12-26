import { Platform } from 'react-native';
import { t } from 'utils';

// iOS 26 moved the filter setting from the Settings app into Messages, so the
// steps, the illustrations and the button differ. Platform.Version is a string
// such as "26.1" on iOS (and an API level on Android, hence the OS check).
export const isFilterInMessages = (
  os = Platform.OS,
  version = Platform.Version,
) => os === 'ios' && parseInt(version, 10) >= 26;

const intro = () => ({
  key: '0',
  isSpecial: true,
  title: t('welcome.welcomeTitle'),
  sections: [
    {
      icon: 'shield-account',
      title: t('welcome.secSecure'),
    },
    {
      icon: 'open-source-initiative',
      title: t('welcome.secOpenSource'),
    },
    {
      icon: 'square-edit-outline',
      title: t('welcome.secCustomizable'),
    },
  ],
});

// Up to iOS 18: Settings > Messages > Unknown & Spam, with screenshots.
const settingsSteps = () => [
  {
    key: '1',
    title: t('welcome.slide1Title'),
    description: t('welcome.slide1Desc'),
    image: require('assets/image1.png'),
  },
  {
    key: '2',
    title: t('welcome.slide2Title'),
    description: t('welcome.slide2Desc'),
    image: require('assets/image2.png'),
  },
  {
    key: '3',
    title: t('welcome.slide3Title'),
    description: t('welcome.slide3Desc'),
    image: require('assets/image3.png'),
  },
];

// From iOS 26: Messages > Filters > Manage Filtering > Text Message Filter.
// Drawn from icons, because the screenshots above show the old screens.
const messagesSteps = () => [
  {
    key: '1',
    icon: 'message-text',
    title: t('welcome.ios26Slide1Title'),
    description: t('welcome.ios26Slide1Desc'),
  },
  {
    key: '2',
    icon: 'filter-variant',
    title: t('welcome.ios26Slide2Title'),
    description: t('welcome.ios26Slide2Desc'),
  },
  {
    key: '3',
    icon: 'toggle-switch',
    title: t('welcome.ios26Slide3Title'),
    description: t('welcome.ios26Slide3Desc'),
  },
];

export const getSlides = (inMessages = isFilterInMessages()) => [
  intro(),
  ...(inMessages ? messagesSteps() : settingsSteps()),
];
