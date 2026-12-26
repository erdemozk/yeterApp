import React from 'react';
import style from './style';
import { TouchableOpacity } from 'react-native';
import Icon from 'react-native-vector-icons/MaterialCommunityIcons';

const AddButton = ({ onPress, label }) => (
  <TouchableOpacity
    style={style.addIcon}
    onPress={onPress}
    accessibilityRole="button"
    accessibilityLabel={label}>
    <Icon name="plus" size={32} color="#FFFFFF" />
  </TouchableOpacity>
);

export default AddButton;
