import React from 'react';
import style from './style';
import { useTheme } from '@hooks';
import { t, notifyInfo, notifyError } from 'utils';
import { View, Text, Alert } from 'react-native';
import Icon from 'react-native-vector-icons/MaterialCommunityIcons';

const SelectBar = ({
  words,
  prepareData,
  removeWords,
  setSelectMode,
  selectedWords,
  setSelectedWords,
}) => {
  const handleDelete = () =>
    Alert.alert(t('common.areYouSure'), t('select.deleteSelectedConfirm'), [
      {
        text: t('common.cancel'),
        style: 'cancel',
      },
      {
        text: t('common.delete'),
        style: 'destructive',
        onPress: async () => {
          try {
            const wordsToRemove = selectedWords.map(word => word.title);
            const updatedWords = await removeWords(wordsToRemove);
            prepareData(updatedWords);
            setSelectMode(false);
            setSelectedWords([]);
            notifyInfo(t('select.wordsDeleted'));
          } catch (e) {
            notifyError(t('select.deleteWordsFailed'), e.message);
          }
        },
      },
    ]);

  const handleExitSelectMode = () => setSelectMode(false);

  const handleSelectAllorNone = () => {
    if (selectedWords.length !== words.length) {
      return setSelectedWords(words);
    }
    return setSelectedWords([]);
  };

  return (
    <View
      style={[
        style.container,
        {
          backgroundColor: useTheme('touchBackground'),
          borderColor: useTheme('touchBorder'),
        },
      ]}>
      <View style={style.leftSideContainer}>
        <Icon
          size={26}
          name="close"
          onPress={handleExitSelectMode}
          color={useTheme('textColor')}
        />
        <Text
          style={{
            fontSize: 14,
            color: useTheme('textColor'),
          }}>
          {t('select.selected', { count: selectedWords.length })}
        </Text>
      </View>
      <View style={style.rightSideContainer}>
        <Icon
          size={26}
          name={
            selectedWords.length !== words.length
              ? 'expand-all-outline'
              : 'collapse-all-outline'
          }
          onPress={handleSelectAllorNone}
          color={useTheme('textColor')}
        />
        <Icon
          size={26}
          name="delete-outline"
          onPress={handleDelete}
          color={useTheme('textColor')}
        />
      </View>
    </View>
  );
};

export default React.memo(SelectBar);
