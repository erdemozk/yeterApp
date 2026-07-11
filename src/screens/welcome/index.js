import React, { useRef, useCallback, useState, useEffect } from 'react';
import {
  View,
  Text,
  Image,
  FlatList,
  Dimensions,
  TouchableOpacity,
  SafeAreaView,
  StatusBar,
  Animated,
  Linking,
} from 'react-native';
import { t } from 'utils';
import { useTheme } from '@hooks';
import { WELCOME_SHOWN_KEY } from '_constants';
import { useNavigation } from '@react-navigation/native';
import AsyncStorage from '@react-native-async-storage/async-storage';
import Icon from 'react-native-vector-icons/MaterialCommunityIcons';
import slides from './slides';
import styles from './style';

const { width } = Dimensions.get('window');

const Pagination = React.memo(({ data, scrollX }) => {
  return (
    <View style={styles.paginationContainer}>
      {data.map((_, i) => {
        const inputRange = [(i - 1) * width, i * width, (i + 1) * width];

        const dotWidth = scrollX.interpolate({
          inputRange,
          outputRange: [8, 24, 8],
          extrapolate: 'clamp',
        });

        const opacity = scrollX.interpolate({
          inputRange,
          outputRange: [0.3, 1, 0.3],
          extrapolate: 'clamp',
        });

        return (
          <Animated.View
            key={i.toString()}
            style={[styles.dot, { width: dotWidth, opacity }]}
          />
        );
      })}
    </View>
  );
});

const WelcomePage = () => {
  const navigation = useNavigation();
  const isDarkMode = useTheme();
  const flatListRef = useRef(null);
  const scrollX = useRef(new Animated.Value(0)).current;
  const [currentIndex, setCurrentIndex] = useState(0);

  const animatedValues = useRef(
    Array(6)
      .fill(0)
      .map(() => new Animated.Value(0)),
  ).current;

  useEffect(() => {
    const animations = animatedValues.map(value => {
      return Animated.timing(value, {
        toValue: 1,
        duration: 500,
        useNativeDriver: true,
      });
    });
    Animated.stagger(100, animations).start();
  }, [animatedValues]);

  const onGetStarted = useCallback(async () => {
    if (currentIndex !== slides.length - 1)
      return flatListRef.current.scrollToIndex(
        { index: slides.length - 1 },
        { animated: true },
      );

    try {
      await AsyncStorage.setItem(WELCOME_SHOWN_KEY, 'true');
      navigation.navigate('Home');
    } catch (e) {}
  }, [navigation, currentIndex]);

  const openSettings = useCallback(() => {
    Linking.openURL('App-prefs:com.apple.MobileSMS');
  }, []);

  const viewabilityConfig = useRef({
    viewAreaCoveragePercentThreshold: 50,
  }).current;

  const onViewableItemsChanged = useCallback(({ viewableItems }) => {
    if (viewableItems.length > 0) setCurrentIndex(viewableItems[0].index);
  }, []);

  const renderItem = useCallback(
    ({ item }) => {
      const textColor = isDarkMode ? 'white' : 'black';
      const descriptionColor = isDarkMode ? 'rgba(255, 255, 255, 0.8)' : '#666';

      if (item.isSpecial) {
        const createAnimatedStyle = index => {
          return {
            opacity: animatedValues[index],
            transform: [
              {
                translateY: animatedValues[index].interpolate({
                  inputRange: [0, 1],
                  outputRange: [-20, 0],
                }),
              },
            ],
          };
        };

        return (
          <View style={[styles.slide, styles.specialSlide]}>
            <Animated.Text style={[styles.logoText, createAnimatedStyle(0)]}>
              Yeter
            </Animated.Text>
            <Animated.Image
              style={[styles.logoImage, createAnimatedStyle(1)]}
              source={
                isDarkMode
                  ? require('assets/logo-dark.png')
                  : require('assets/logo.png')
              }
            />
            <Animated.Text
              style={[
                styles.title,
                { color: textColor, marginTop: 10, fontSize: 28 },
                createAnimatedStyle(2),
              ]}>
              {item.title}
            </Animated.Text>
            <View style={styles.sectionsContainer}>
              {item.sections.map((section, index) => (
                <Animated.View
                  key={index}
                  style={[styles.section, createAnimatedStyle(index + 3)]}>
                  <Icon
                    size={50}
                    color="#3A76F0"
                    name={section.icon}
                    style={styles.sectionIcon}
                  />
                  <View style={styles.sectionTextContainer}>
                    <Text style={[styles.sectionTitle, { color: textColor }]}>
                      {section.title}
                    </Text>
                  </View>
                </Animated.View>
              ))}
            </View>
          </View>
        );
      }

      return (
        <View style={styles.slide}>
          {item.image ? (
            <Image
              source={item.image}
              style={styles.image}
              resizeMode="contain"
            />
          ) : (
            <View style={styles.imagePlaceholder} />
          )}
          <View style={styles.textContainer}>
            <Text style={[styles.title, { color: textColor }]}>
              {item.title}
            </Text>
            <Text style={[styles.description, { color: descriptionColor }]}>
              {item.description}
            </Text>
          </View>
        </View>
      );
    },
    [isDarkMode, animatedValues],
  );

  return (
    <SafeAreaView
      style={{ flex: 1, backgroundColor: isDarkMode ? '#161A1D' : '#fff' }}>
      <StatusBar barStyle={isDarkMode ? 'light-content' : 'dark-content'} />
      <View style={styles.container}>
        {currentIndex !== 0 && (
          <Text
            style={[
              styles.mainTitle,
              { color: isDarkMode ? 'white' : 'black' },
            ]}>
            {t('welcome.howToSetup')}
          </Text>
        )}
        <FlatList
          ref={flatListRef}
          data={slides}
          renderItem={renderItem}
          horizontal
          pagingEnabled
          showsHorizontalScrollIndicator={false}
          keyExtractor={item => item.key}
          onScroll={Animated.event(
            [{ nativeEvent: { contentOffset: { x: scrollX } } }],
            { useNativeDriver: false },
          )}
          scrollEventThrottle={16}
          style={styles.flatList}
          onViewableItemsChanged={onViewableItemsChanged}
          viewabilityConfig={viewabilityConfig}
        />
        <View style={styles.footer}>
          <Pagination data={slides} scrollX={scrollX} />
          {currentIndex === slides.length - 1 && (
            <View style={styles.settingsButtonContainer}>
              <TouchableOpacity
                style={styles.settingsButton}
                onPress={openSettings}>
                <Text style={styles.settingsButtonText}>
                  {t('welcome.goToSettings')}
                </Text>
              </TouchableOpacity>
              <TouchableOpacity style={styles.button} onPress={onGetStarted}>
                <Text style={styles.buttonText}>{t('welcome.getStarted')}</Text>
              </TouchableOpacity>
            </View>
          )}
        </View>
      </View>
    </SafeAreaView>
  );
};

export default WelcomePage;
