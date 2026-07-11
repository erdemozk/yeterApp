import { t } from 'utils';

export default [
  {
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
  },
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
