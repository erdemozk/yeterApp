import { StyleSheet } from 'react-native';

export default StyleSheet.create({
  // Outer touchable holds only the layout margins.
  pressWrap: {
    marginTop: 12,
    marginBottom: 6,
    marginHorizontal: 10,
  },
  // iOS can't clip content and cast a shadow on the same view, so the shadow
  // lives here (no clipping) and wraps the clipping layer below.
  cardShadow: {
    borderRadius: 18,
    shadowOffset: { width: 0, height: 6 },
    shadowOpacity: 0.1,
    shadowRadius: 14,
    elevation: 2,
  },
  cardInner: {
    borderWidth: 1,
    borderRadius: 18,
    overflow: 'hidden',
    justifyContent: 'center',
  },
  fullContent: {
    alignItems: 'center',
    paddingTop: 18,
    paddingBottom: 16,
    paddingHorizontal: 16,
  },
  badge: {
    width: 44,
    height: 44,
    borderRadius: 22,
    alignItems: 'center',
    justifyContent: 'center',
  },
  number: {
    fontSize: 42,
    fontWeight: '800',
    lineHeight: 46,
    marginTop: 8,
  },
  label: {
    fontSize: 15,
    fontWeight: '700',
    marginTop: 0,
  },
  subtitle: {
    fontSize: 12,
    marginTop: 2,
    textAlign: 'center',
  },
  chipsRow: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    justifyContent: 'center',
    marginTop: 14,
  },
  chip: {
    flexDirection: 'row',
    alignItems: 'center',
    borderWidth: 1,
    borderRadius: 999,
    paddingVertical: 5,
    paddingHorizontal: 10,
    marginHorizontal: 3,
    marginVertical: 3,
  },
  chipIcon: {
    marginRight: 5,
  },
  chipText: {
    fontSize: 12,
    fontWeight: '600',
  },
  // Minimized summary row, laid over the card and centered vertically.
  compactRow: {
    ...StyleSheet.absoluteFillObject,
    flexDirection: 'row',
    alignItems: 'center',
    paddingHorizontal: 16,
  },
  compactBadge: {
    width: 28,
    height: 28,
    borderRadius: 14,
    alignItems: 'center',
    justifyContent: 'center',
    marginRight: 10,
  },
  compactNumber: {
    fontSize: 20,
    fontWeight: '800',
    marginRight: 6,
  },
  compactLabel: {
    flexShrink: 1,
    fontSize: 14,
    fontWeight: '700',
  },
  compactSpacer: {
    flex: 1,
  },
  compactStat: {
    flexDirection: 'row',
    alignItems: 'center',
    marginLeft: 14,
  },
  compactStatText: {
    fontSize: 13,
    fontWeight: '700',
    marginLeft: 4,
  },
});
