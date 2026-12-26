import { t } from 'utils';

// Explains a classifyMessage() answer. `score` is the model's spam probability
// (0..1) and is null when a word or a taught message decided before the model.
const describeResult = ({ reason, match, score }) => {
  const percent = score == null ? null : Math.round(score * 100);

  switch (reason) {
    case 'allowWord':
      return t('tester.reasonAllowWord', { word: match });
    case 'userHam':
      return t('tester.reasonUserHam');
    case 'keyword':
      return t('tester.reasonKeyword', { word: match });
    case 'userSpam':
      return t('tester.reasonUserSpam');
    case 'model':
      return t('tester.reasonModel', { percent });
    default:
      return percent === null
        ? t('tester.reasonNone')
        : t('tester.reasonNoneScore', { percent });
  }
};

export default describeResult;
