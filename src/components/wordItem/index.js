import React from 'react';
import { Text, TouchableOpacity } from 'react-native';
import { useTheme } from '@hooks';
import style from './style';

const WordItem = ({
  item,
  selectMode,
  deleteWord,
  selectedWords,
  setSelectMode,
  setSelectedWords,
}) => {
  const isSelected =
    selectMode && selectedWords.some(word => word.id === item.id);

  const TextItem = ({ item }) => (
    <Text
      style={{
        color: isSelected ? useTheme('selectedColor') : useTheme('textColor'),
      }}>
      {item.title}
    </Text>
  );

  const handleOnLongPress = item => {
    if (selectMode) return;
    setSelectMode(true);
    setSelectedWords([item]);
  };

  const handleOnPress = () => {
    if (selectMode) {
      if (isSelected) {
        setSelectedWords(selectedWords.filter(word => word.id !== item.id));
      } else {
        setSelectedWords([...selectedWords, item]);
      }
    } else {
      deleteWord(item);
    }
  };

  return (
    <TouchableOpacity
      onLongPress={() => handleOnLongPress(item)}
      onPress={handleOnPress}
      style={[
        style.itemWrapper,
        {
          borderColor: isSelected
            ? useTheme('selectedColor')
            : useTheme('touchBorder'),
          backgroundColor: useTheme('touchBackground'),
        },
      ]}>
      <TextItem item={item} />
    </TouchableOpacity>
  );
};

export default React.memo(WordItem);
