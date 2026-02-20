import { StyleSheet, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';

import { IconSymbol } from '@/components/ui/icon-symbol';
import { ThemedText } from '@/components/themed-text';
import { ThemedView } from '@/components/themed-view';
import { Colors, Fonts } from '@/constants/theme';
import { useColorScheme } from '@/hooks/use-color-scheme';

const FLOATING_TAB_OFFSET = 96;

export default function ExploreScreen() {
  const insets = useSafeAreaInsets();
  const colorScheme = useColorScheme();
  const theme = Colors[colorScheme ?? 'dark'];

  return (
    <ThemedView style={styles.container}>
      <View style={[styles.content, { paddingTop: 28, paddingBottom: insets.bottom + FLOATING_TAB_OFFSET }]}>
        <View style={styles.header}>
          <View style={[styles.iconWrap, { backgroundColor: theme.card }]}>
            <IconSymbol size={40} name="sparkles" color={theme.tint} />
          </View>
          <ThemedText
            type="title"
            style={[styles.title, { fontFamily: Fonts.rounded }]}>
            Explore
          </ThemedText>
          <ThemedText style={styles.subtitle}>
            Discover prompts, threads, and more. Coming soon.
          </ThemedText>
        </View>

        <View style={[styles.placeholder, { borderColor: theme.border }]}>
          <IconSymbol size={32} name="sparkles" color={theme.tabIconDefault} />
          <ThemedText style={styles.placeholderText}>Explore content will go here</ThemedText>
        </View>
      </View>
    </ThemedView>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
  },
  content: {
    flex: 1,
    paddingHorizontal: 24,
  },
  header: {
    alignItems: 'center',
    gap: 12,
    marginBottom: 32,
  },
  iconWrap: {
    width: 72,
    height: 72,
    borderRadius: 20,
    alignItems: 'center',
    justifyContent: 'center',
  },
  title: {
    fontSize: 28,
  },
  subtitle: {
    fontSize: 16,
    lineHeight: 22,
    textAlign: 'center',
    opacity: 0.8,
  },
  placeholder: {
    flex: 1,
    borderWidth: 1,
    borderStyle: 'dashed',
    borderRadius: 16,
    alignItems: 'center',
    justifyContent: 'center',
    gap: 12,
  },
  placeholderText: {
    fontSize: 15,
    opacity: 0.6,
  },
});