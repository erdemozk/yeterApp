import React from 'react';
import style from './style';
import { useTheme } from '@hooks';
import { View, Text, TouchableOpacity } from 'react-native';
import Icon from 'react-native-vector-icons/MaterialCommunityIcons';

// Full-width row that opens another screen.
const LinkRow = ({ icon, label, onPress }) => {
  const labelColor = useTheme('text');
  const mutedColor = useTheme('textColor');
  const accentColor = useTheme('selectedColor');
  const accentSoft = useTheme('accentSoft');
  const backgroundColor = useTheme('touchBackground');
  const borderColor = useTheme('touchBorder');

  return (
    <TouchableOpacity
      activeOpacity={0.7}
      onPress={onPress}
      accessibilityRole="button"
      accessibilityLabel={label}
      style={[style.row, { backgroundColor, borderColor }]}>
      <View style={[style.badge, { backgroundColor: accentSoft }]}>
        <Icon name={icon} size={16} color={accentColor} />
      </View>
      <Text style={[style.label, { color: labelColor }]}>{label}</Text>
      <Icon name="chevron-right" size={20} color={mutedColor} />
    </TouchableOpacity>
  );
};

export default LinkRow;
