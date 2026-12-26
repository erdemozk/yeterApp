import React from 'react';
import style from './style';
import { useTheme } from '@hooks';
import { t } from 'utils';
import { View, TextInput } from 'react-native';
import Icon from 'react-native-vector-icons/MaterialCommunityIcons';

const SearchBar = ({ searchWord, setSearchWord }) => {
  const textColor = useTheme('text');
  const mutedColor = useTheme('textColor');
  const borderColor = useTheme('touchBorder');
  const backgroundColor = useTheme('touchBackground');

  return (
    <View style={[style.container, { borderColor, backgroundColor }]}>
      <Icon name="magnify" size={20} color={mutedColor} style={style.icon} />
      <TextInput
        value={searchWord}
        onChangeText={setSearchWord}
        clearButtonMode="while-editing"
        autoCapitalize="none"
        placeholder={t('home.search')}
        placeholderTextColor={mutedColor}
        autoCorrect={false}
        style={[style.textInput, { color: textColor }]}
      />
    </View>
  );
};

export default React.memo(SearchBar);
