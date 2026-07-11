import { Notifier, NotifierComponents } from 'react-native-notifier';

export { t, locale } from './i18n';

const notify = (alertType, title, description) =>
  Notifier.showNotification({
    title,
    description: description || null,
    Component: NotifierComponents.Alert,
    componentProps: {
      alertType,
    },
  });

export const notifyError = (title = 'An error occurred', description) =>
  notify('error', title, description);

export const notifySuccess = (title = 'Success', description) =>
  notify('success', title, description);

export const notifyInfo = (title = 'Information', description) =>
  notify('info', title, description);
