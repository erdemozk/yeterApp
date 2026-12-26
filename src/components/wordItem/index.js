import React from 'react';
import { View, Text, TouchableOpacity } from 'react-native';
import { useTheme } from '@hooks';
import { t } from 'utils';
import Icon from 'react-native-vector-icons/MaterialCommunityIcons';
import style from './style';

const WordItem = ({
  word,
  mode,
  selectMode,
  isSelected,
  onDelete,
  onToggle,
  onStartSelecting,
}) => {
  const labelColor = useTheme('text');
  const mutedColor = useTheme('textColor');
  const accentColor = useTheme('selectedColor');
  const accentSoft = useTheme('accentSoft');
  const touchBackground = useTheme('touchBackground');
  const touchBorder = useTheme('touchBorder');
  const danger = useTheme('danger');
  const dangerSoft = useTheme('dangerSoft');
  const success = useTheme('success');
  const successSoft = useTheme('successSoft');

  const isAllow = mode === 'allow';

  // Leading status badge: a selection checkbox while picking, otherwise a
  // block/allow indicator so the two lists read differently at a glance.
  let badgeIcon = isAllow ? 'check' : 'block-helper';
  let badgeColor = isAllow ? success : danger;
  let badgeBackground = isAllow ? successSoft : dangerSoft;
  if (selectMode) {
    badgeIcon = isSelected ? 'checkbox-marked-circle' : 'circle-outline';
    badgeColor = isSelected ? accentColor : mutedColor;
    badgeBackground = isSelected ? accentSoft : 'transparent';
  }

  const accessibilityProps = selectMode
    ? {
        accessibilityRole: 'checkbox',
        accessibilityState: { checked: isSelected },
      }
    : {
        accessibilityRole: 'button',
        accessibilityHint: t('common.delete'),
      };

  return (
    <TouchableOpacity
      activeOpacity={0.7}
      onPress={() => (selectMode ? onToggle(word) : onDelete(word))}
      onLongPress={selectMode ? undefined : () => onStartSelecting(word)}
      accessibilityLabel={word}
      {...accessibilityProps}
      style={[
        style.row,
        {
          backgroundColor: isSelected ? accentSoft : touchBackground,
          borderColor: isSelected ? accentColor : touchBorder,
        },
      ]}>
      <View style={[style.badge, { backgroundColor: badgeBackground }]}>
        <Icon name={badgeIcon} size={18} color={badgeColor} />
      </View>
      <Text
        numberOfLines={1}
        style={[style.word, { color: isSelected ? accentColor : labelColor }]}>
        {word}
      </Text>
      {!selectMode && (
        <Icon name="trash-can-outline" size={18} color={mutedColor} />
      )}
    </TouchableOpacity>
  );
};

export default React.memo(WordItem);
