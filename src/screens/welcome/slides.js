export default [
  {
    key: '0',
    isSpecial: true,
    title: 'Welcome to Yeter',
    sections: [
      {
        icon: 'shield-account',
        title: 'Secure and Private',
      },
      {
        icon: 'open-source-initiative',
        title: 'Open Source Project',
      },
      {
        icon: 'square-edit-outline',
        title: 'Easy to Use and Customizable',
      },
    ],
  },
  {
    key: '1',
    title: 'Go to Settings',
    description:
      'On your iPhone, go to the Settings app and scroll down, then tap on Messages to open its settings.',
    image: require('assets/image1.png'),
  },
  {
    key: '2',
    title: 'Find Message Filtering',
    description:
      'Within the Messages settings, locate and tap on Unknown & Spam.',
    image: require('assets/image2.png'),
  },
  {
    key: '3',
    title: 'Enable Yeter',
    description:
      'Toggle on the Filter Unknown Senders switch if it’s not already enabled. In the SMS Filtering section, select Yeter.',
    image: require('assets/image3.png'),
  },
];
