import React from 'react';
import { View, Text } from 'react-native';
import { useTheme } from '@hooks';
import Icon from 'react-native-vector-icons/MaterialCommunityIcons';
import styles from './style';

// Illustration for the iOS 26 setup slides: the numbered steps with the current
// one highlighted. It repeats the slide's own text, so it is hidden from
// VoiceOver.
const StepsCard = ({ steps, current }) => {
  const cardBackground = useTheme('touchBackground');
  const borderColor = useTheme('touchBorder');
  const accentColor = useTheme('selectedColor');
  const accentSoft = useTheme('accentSoft');
  const textColor = useTheme('text');
  const mutedColor = useTheme('textColor');

  return (
    <View
      accessibilityElementsHidden
      importantForAccessibility="no-hide-descendants"
      style={[
        styles.stepsCard,
        { backgroundColor: cardBackground, borderColor },
      ]}>
      {steps.map((step, index) => {
        const isCurrent = step.key === current;
        const numberColor = isCurrent ? 'white' : accentColor;
        return (
          <View
            key={step.key}
            style={[
              styles.step,
              isCurrent && {
                backgroundColor: accentSoft,
                borderColor: accentColor,
              },
            ]}>
            <View
              style={[
                styles.stepNumber,
                { backgroundColor: isCurrent ? accentColor : accentSoft },
              ]}>
              <Text
                allowFontScaling={false}
                style={[styles.stepNumberText, { color: numberColor }]}>
                {index + 1}
              </Text>
            </View>
            <Text
              style={[
                styles.stepTitle,
                { color: isCurrent ? textColor : mutedColor },
              ]}>
              {step.title}
            </Text>
            <Icon
              name={step.icon}
              size={28}
              color={isCurrent ? accentColor : mutedColor}
            />
          </View>
        );
      })}
    </View>
  );
};

export default StepsCard;
