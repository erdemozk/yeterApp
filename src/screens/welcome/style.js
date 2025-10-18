import { StyleSheet, Dimensions } from 'react-native';

const { width, height } = Dimensions.get('window');

export default StyleSheet.create({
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
    justifyContent: 'space-around',
    alignItems: 'center',
    paddingHorizontal: 20,
  },
  settingsButton: {
    backgroundColor: 'transparent',
    paddingVertical: 15,
    borderRadius: 25,
    paddingHorizontal: 20,
    borderWidth: 1,
    borderColor: '#3A76F0',
  },
  settingsButtonText: {
    color: '#3A76F0',
    fontSize: 16,
    fontWeight: 'bold',
  },
  button: {
    backgroundColor: '#3A76F0',
    paddingVertical: 15,
    borderRadius: 25,
    width: '48%',
    alignItems: 'center',
  },
  buttonText: {
    color: 'white',
    fontSize: 16,
    fontWeight: 'bold',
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
  imagePlaceholder: {
    width: width * 0.8,
    height: height * 0.4,
    backgroundColor: '#f0f0f0',
    borderRadius: 10,
  },
});
