import { StyleSheet, Dimensions } from 'react-native';

const { width, height } = Dimensions.get('window');

export default StyleSheet.create({
  screen: {
    flex: 1,
  },
  paginationContainer: {
    flexDirection: 'row',
    paddingVertical: 20,
    alignItems: 'center',
    justifyContent: 'center',
  },
  dot: {
    height: 8,
    borderRadius: 4,
    backgroundColor: '#3A76F0',
    marginHorizontal: 4,
  },
  slide: {
    width: width,
    alignItems: 'center',
    paddingHorizontal: 20,
    flex: 1,
  },
  image: {
    width: width * 0.7,
    height: height * 0.55,
    marginVertical: 10,
  },
  textContainer: {
    marginTop: 10,
    alignItems: 'center',
  },
  title: {
    fontSize: 24,
    fontWeight: 'bold',
    textAlign: 'center',
    marginBottom: 16,
  },
  welcomeTitle: {
    fontSize: 28,
    marginTop: 10,
  },
  description: {
    fontSize: 16,
    textAlign: 'center',
    lineHeight: 24,
  },
  container: {
    flex: 1,
    justifyContent: 'center',
    alignItems: 'center',
  },
  mainTitle: {
    fontSize: 28,
    fontWeight: 'bold',
  },
  flatList: {
    flex: 1,
  },
  footer: {
    paddingBottom: 20,
    width: '100%',
  },
  settingsButtonContainer: {
    flexDirection: 'row',
    alignItems: 'stretch',
    gap: 12,
    paddingHorizontal: 20,
  },
  settingsButton: {
    flex: 1,
    alignItems: 'center',
    justifyContent: 'center',
    backgroundColor: 'transparent',
    paddingVertical: 15,
    borderRadius: 25,
    paddingHorizontal: 10,
    borderWidth: 1,
    borderColor: '#3A76F0',
  },
  settingsButtonText: {
    color: '#3A76F0',
    fontSize: 16,
    fontWeight: 'bold',
    textAlign: 'center',
  },
  button: {
    flex: 1,
    alignItems: 'center',
    justifyContent: 'center',
    backgroundColor: '#3A76F0',
    paddingVertical: 15,
    paddingHorizontal: 10,
    borderRadius: 25,
  },
  buttonText: {
    color: 'white',
    fontSize: 16,
    fontWeight: 'bold',
    textAlign: 'center',
  },
  logoText: {
    fontSize: 48,
    fontWeight: 'bold',
    color: '#3A76F0',
  },
  logoImage: {
    width: 200,
    height: 200,
    marginVertical: 20,
    resizeMode: 'contain',
  },
  specialSlide: {
    justifyContent: 'flex-start',
    paddingTop: height * 0.005,
  },
  sectionsContainer: {
    marginTop: 30,
    paddingLeft: 20,
    width: '100%',
  },
  section: {
    flexDirection: 'row',
    alignItems: 'center',
    marginBottom: 25,
  },
  sectionIcon: {
    marginRight: 20,
  },
  sectionTextContainer: {
    flex: 1,
  },
  sectionTitle: {
    fontSize: 18,
    fontWeight: 'bold',
    marginBottom: 4,
  },
  sectionDescription: {
    fontSize: 14,
    lineHeight: 20,
  },
  stepsSlide: {
    width: width,
  },
  stepsSlideContent: {
    flexGrow: 1,
    alignItems: 'center',
    justifyContent: 'center',
    paddingHorizontal: 20,
    paddingVertical: 20,
  },
  stepsCard: {
    alignSelf: 'stretch',
    borderWidth: 1,
    borderRadius: 18,
    padding: 10,
    gap: 8,
    marginBottom: 20,
  },
  step: {
    flexDirection: 'row',
    alignItems: 'center',
    borderWidth: 1,
    borderColor: 'transparent',
    borderRadius: 12,
    paddingVertical: 16,
    paddingHorizontal: 12,
  },
  stepNumber: {
    width: 32,
    height: 32,
    borderRadius: 16,
    alignItems: 'center',
    justifyContent: 'center',
    marginRight: 12,
  },
  stepNumberText: {
    fontSize: 16,
    fontWeight: '700',
  },
  stepTitle: {
    flex: 1,
    fontSize: 17,
    fontWeight: '600',
    marginRight: 8,
  },
});
