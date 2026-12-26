import React from 'react';
import style from './style';
import { useTheme } from '@hooks';
import { t } from 'utils';
import { View, Text, TouchableOpacity } from 'react-native';
import Icon from 'react-native-vector-icons/MaterialCommunityIcons';

const HIT_SLOP = { top: 8, bottom: 8, left: 8, right: 8 };

const SelectBar = ({ count, allSelected, onToggleAll, onDelete, onClose }) => {
  const mutedColor = useTheme('textColor');
  const borderColor = useTheme('touchBorder');
  const backgroundColor = useTheme('touchBackground');

  const renderButton = (icon, onPress, props) => (
    <TouchableOpacity
      hitSlop={HIT_SLOP}
      onPress={onPress}
      accessibilityRole="button"
      {...props}>
      <Icon size={26} name={icon} color={mutedColor} />
    </TouchableOpacity>
  );

  return (
    <View style={[style.container, { backgroundColor, borderColor }]}>
      <View style={style.leftSideContainer}>
        {renderButton('close', onClose, {
          accessibilityLabel: t('select.close'),
        })}
        <Text style={[style.count, { color: mutedColor }]}>
          {t('select.selected', { count })}
        </Text>
      </View>
      <View style={style.rightSideContainer}>
        {renderButton(
          allSelected ? 'collapse-all-outline' : 'expand-all-outline',
          onToggleAll,
          {
            accessibilityRole: 'checkbox',
            accessibilityLabel: t('select.all'),
            accessibilityState: { checked: allSelected },
          },
        )}
        {renderButton('delete-outline', onDelete, {
          disabled: count === 0,
          style: count === 0 && style.disabled,
          accessibilityLabel: t('common.delete'),
        })}
      </View>
    </View>
  );
};

export default React.memo(SelectBar);
