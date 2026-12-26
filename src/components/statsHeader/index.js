import React, { useRef, useState } from 'react';
import style from './style';
import { useTheme } from '@hooks';
import { t } from 'utils';
import { View, Text, TouchableOpacity, Animated } from 'react-native';
import Icon from 'react-native-vector-icons/MaterialCommunityIcons';

// Border-box height of the card once minimized (a slim pinned bar).
const COLLAPSED_HEIGHT = 60;
// cardInner's 1px top + 1px bottom border — the only chrome between the
// measured content height and the card's border-box height.
const CARD_BORDER = 2;

// Shows how much spam Yeter has caught, or how many words it blocks when that
// is unknown. The Message Filter extension writes the counters and the app only
// reads and resets them, but on a device iOS may not let the filter's writes
// through (see ios/Shared/BlockCounters.swift). A total of 0 therefore means
// "not known", never "nothing blocked", and must not be shown as a number.
// Long-press resets a non-zero counter (confirmed by the caller via onReset).
//
// `collapseProgress` (an Animated.Value, 0 = expanded, 1 = minimized) is owned
// by Home and driven by the list scroll position. As it grows the card folds
// down: the full hero content fades/lifts out and a slim summary row fades in.
const StatsHeader = ({ stats, onReset, collapseProgress }) => {
  // Hooks must run unconditionally and in a stable order, so resolve every color up front.
  const cardBackground = useTheme('touchBackground');
  const cardBorder = useTheme('touchBorder');
  const accentColor = useTheme('selectedColor');
  const accentSoft = useTheme('accentSoft');
  const labelColor = useTheme('text');
  const mutedColor = useTheme('textColor');
  const chipBackground = useTheme('chipBackground');
  const shadowColor = useTheme('shadow');

  const hasTotal = stats?.total > 0;
  const number = hasTotal ? stats.total : stats?.wordCount ?? '–';
  const label = hasTotal ? t('stats.label') : t('stats.wordsLabel');
  const subtitle = hasTotal ? t('stats.subtitle') : t('stats.wordsSubtitle');

  // Natural height of the hero content, measured once it lays out; until then we
  // let the card auto-size (no animated height yet) so nothing flashes.
  const [contentHeight, setContentHeight] = useState(0);
  const fallbackProgress = useRef(new Animated.Value(0)).current;
  const progress = collapseProgress ?? fallbackProgress;

  const cardHeight = contentHeight
    ? progress.interpolate({
        inputRange: [0, 1],
        outputRange: [contentHeight + CARD_BORDER, COLLAPSED_HEIGHT],
      })
    : undefined;

  // Hero fades and lifts away early in the collapse; the compact row fades in
  // over the back half so the two never muddy each other.
  const fullOpacity = progress.interpolate({
    inputRange: [0, 0.55],
    outputRange: [1, 0],
    extrapolate: 'clamp',
  });
  const fullTranslate = progress.interpolate({
    inputRange: [0, 1],
    outputRange: [0, -14],
  });
  const fullScale = progress.interpolate({
    inputRange: [0, 1],
    outputRange: [1, 0.94],
  });
  const compactOpacity = progress.interpolate({
    inputRange: [0.45, 1],
    outputRange: [0, 1],
    extrapolate: 'clamp',
  });

  const renderChip = (icon, text) => (
    <View
      style={[
        style.chip,
        { backgroundColor: chipBackground, borderColor: cardBorder },
      ]}>
      <Icon name={icon} size={13} color={accentColor} style={style.chipIcon} />
      <Text style={[style.chipText, { color: mutedColor }]}>{text}</Text>
    </View>
  );

  const renderCompactStat = (icon, value) => (
    <View style={style.compactStat}>
      <Icon name={icon} size={13} color={accentColor} />
      <Text style={[style.compactStatText, { color: mutedColor }]}>
        {value}
      </Text>
    </View>
  );

  return (
    <TouchableOpacity
      activeOpacity={hasTotal ? 0.85 : 1}
      onLongPress={hasTotal ? onReset : undefined}
      style={style.pressWrap}>
      {/* Shadow layer — cannot also clip, so it stays a plain rounded box. */}
      <Animated.View
        style={[
          style.cardShadow,
          { backgroundColor: cardBackground, shadowColor },
        ]}>
        {/* Clipping layer — animated height folds the card; overflow hides the
            hero content as it slides out from under the top edge. */}
        <Animated.View
          style={[
            style.cardInner,
            {
              height: cardHeight,
              backgroundColor: cardBackground,
              borderColor: cardBorder,
            },
          ]}>
          <Animated.View
            onLayout={e => setContentHeight(e.nativeEvent.layout.height)}
            style={[
              style.fullContent,
              {
                opacity: fullOpacity,
                transform: [
                  { translateY: fullTranslate },
                  { scale: fullScale },
                ],
              },
            ]}>
            <View style={[style.badge, { backgroundColor: accentSoft }]}>
              <Icon name="shield-check" size={24} color={accentColor} />
            </View>
            <Text style={[style.number, { color: accentColor }]}>{number}</Text>
            <Text style={[style.label, { color: labelColor }]}>{label}</Text>
            <Text style={[style.subtitle, { color: mutedColor }]}>
              {subtitle}
            </Text>
            <View style={style.chipsRow}>
              {hasTotal ? (
                <>
                  {renderChip(
                    'key-variant',
                    t('stats.byKeyword', { count: stats.byKeyword }),
                  )}
                  {renderChip('brain', t('stats.byAI', { count: stats.byML }))}
                  {renderChip(
                    'school',
                    t('stats.bySample', { count: stats.bySample }),
                  )}
                </>
              ) : (
                renderChip('brain', t('stats.aiFilter'))
              )}
              {stats?.reported > 0 &&
                renderChip(
                  'flag-variant',
                  t('stats.reported', { count: stats.reported }),
                )}
            </View>
          </Animated.View>

          {/* Minimized summary — absolutely filling the card so it doesn't add
              to the measured hero height; centered within whatever height the
              card currently has. */}
          <Animated.View
            pointerEvents="none"
            style={[style.compactRow, { opacity: compactOpacity }]}>
            <View style={[style.compactBadge, { backgroundColor: accentSoft }]}>
              <Icon name="shield-check" size={15} color={accentColor} />
            </View>
            <Text style={[style.compactNumber, { color: accentColor }]}>
              {number}
            </Text>
            <Text
              numberOfLines={1}
              adjustsFontSizeToFit
              minimumFontScale={0.8}
              style={[style.compactLabel, { color: labelColor }]}>
              {label}
            </Text>
            <View style={style.compactSpacer} />
            {hasTotal ? (
              <>
                {renderCompactStat('key-variant', stats.byKeyword)}
                {renderCompactStat('brain', stats.byML)}
                {renderCompactStat('school', stats.bySample)}
              </>
            ) : (
              renderCompactStat('brain', t('stats.aiFilter'))
            )}
          </Animated.View>
        </Animated.View>
      </Animated.View>
    </TouchableOpacity>
  );
};

export default React.memo(StatsHeader);
