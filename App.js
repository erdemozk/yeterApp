import React, { useState, useEffect } from 'react';
import { useTheme } from '@hooks';
import { ActivityIndicator, StatusBar, View, StyleSheet } from 'react-native';
import { Home, Tester, Welcome } from 'screens';
import { WELCOME_SHOWN_KEY } from '_constants';
import { NotifierWrapper } from 'react-native-notifier';
import { NavigationContainer } from '@react-navigation/native';
import AsyncStorage from '@react-native-async-storage/async-storage';
import { GestureHandlerRootView } from 'react-native-gesture-handler';
import { createNativeStackNavigator } from '@react-navigation/native-stack';

const Stack = createNativeStackNavigator();

const LoadingScreen = () => {
  const backgroundColor = useTheme('background');
  const indicatorColor = useTheme('text');
  return (
    <View style={[styles.loadingContainer, { backgroundColor }]}>
      <ActivityIndicator size="large" color={indicatorColor} />
    </View>
  );
};

const App = () => {
  const [initialRoute, setInitialRoute] = useState(null);
  const isDarkMode = useTheme();

  useEffect(() => {
    const checkFirstOpen = async () => {
      try {
        const value = await AsyncStorage.getItem(WELCOME_SHOWN_KEY);
        setInitialRoute(value === 'true' ? 'Home' : 'Welcome');
      } catch (e) {
        setInitialRoute('Welcome');
      }
    };
    checkFirstOpen();
  }, []);

  if (!initialRoute) {
    return <LoadingScreen />;
  }

  return (
    <GestureHandlerRootView style={styles.root}>
      <NotifierWrapper>
        <NavigationContainer>
          <StatusBar barStyle={isDarkMode ? 'light-content' : 'dark-content'} />
          <Stack.Navigator
            initialRouteName={initialRoute}
            screenOptions={{ headerShown: false }}>
            <Stack.Screen name="Welcome" component={Welcome} />
            <Stack.Screen name="Home" component={Home} />
            <Stack.Screen name="Tester" component={Tester} />
          </Stack.Navigator>
        </NavigationContainer>
      </NotifierWrapper>
    </GestureHandlerRootView>
  );
};

const styles = StyleSheet.create({
  root: {
    flex: 1,
  },
  loadingContainer: {
    flex: 1,
    alignItems: 'center',
    justifyContent: 'center',
  },
});

export default App;
