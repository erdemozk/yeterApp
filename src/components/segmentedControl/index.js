import React, { useEffect, useRef, useState } from 'react';
import style from './style';
import { useTheme } from '@hooks';
import { View, TouchableOpacity, Animated } from 'react-native';

// Two-pill switch used to flip the Home list between the blocklist and the
// allowlist. `segments` is [{ key, label }]; `value` is the active key.
//
// A single Animated.Value (the active segment index) drives both a pill that
// slides between segments and each label's color, which cross-fades as the pill
// passes underneath. Non-native driver because color/layout aren't native-able.
const SegmentedControl = ({ segments, value, onChange }) => {
  const activeColor = useTheme('selectedColor');
  const textColor = useTheme('textColor');
  const trackBackground = useTheme('touchBackground');
  const trackBorder = useTheme('touchBorder');

  const count = segments.length;
  const activeIndex = Math.max(
    0,
    segments.findIndex(segment => segment.key === value),
  );

  // Measured from segment 0 (all segments are flex: 1, so widths are equal);
  // the pill can't be sized/positioned until we know it.
  const [segmentWidth, setSegmentWidth] = useState(0);
  const position = useRef(new Animated.Value(activeIndex)).current;

  useEffect(() => {
    Animated.spring(position, {
      toValue: activeIndex,
      useNativeDriver: false,
      speed: 18,
      bounciness: 8,
    }).start();
  }, [activeIndex, position]);

  return (
    <View
      style={[
        style.container,
        { backgroundColor: trackBackground, borderColor: trackBorder },
      ]}>
      {segmentWidth > 0 && (
        <Animated.View
          pointerEvents="none"
          style={[
            style.indicator,
            {
              width: segmentWidth,
              backgroundColor: activeColor,
              transform: [
                {
                  translateX: position.interpolate({
                    inputRange: [0, Math.max(1, count - 1)],
                    outputRange: [0, Math.max(1, count - 1) * segmentWidth],
                  }),
                },
              ],
            },
          ]}
        />
      )}
      {segments.map((segment, index) => (
        <TouchableOpacity
          key={segment.key}
          activeOpacity={0.8}
          onPress={() => onChange(segment.key)}
          onLayout={
            index === 0
              ? e => setSegmentWidth(e.nativeEvent.layout.width)
              : undefined
          }
          style={style.segment}>
          <Animated.Text
            style={[
              style.segmentText,
              {
                color:
                  count < 2
                    ? '#FFFFFF'
                    : position.interpolate({
                        inputRange: segments.map((_, i) => i),
                        outputRange: segments.map((_, i) =>
                          i === index ? '#FFFFFF' : textColor,
                        ),
                      }),
              },
            ]}>
            {segment.label}
          </Animated.Text>
        </TouchableOpacity>
      ))}
    </View>
  );
};

export default React.memo(SegmentedControl);
