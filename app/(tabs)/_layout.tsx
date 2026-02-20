import { Tabs } from 'expo-router';
import React from 'react';
import { Platform } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';

import { ChatTabButton } from '@/components/chat-tab-button';
import { HapticTab } from '@/components/haptic-tab';
import { IconSymbol } from '@/components/ui/icon-symbol';
import { ChatActionsProvider } from '@/contexts/chat-actions-context';
import { Colors } from '@/constants/theme';
import { useColorScheme } from '@/hooks/use-color-scheme';

const TAB_BAR_HEIGHT = 64;
const HORIZONTAL_MARGIN = 24;
const BOTTOM_INSET = 16;

export default function TabLayout() {
  const colorScheme = useColorScheme();
  const theme = Colors[colorScheme ?? 'dark'];
  const isDark = colorScheme === 'dark';

  return (
    <ChatActionsProvider>
      <SafeAreaView style={{ flex: 1 }} edges={['top']}>
        <Tabs
          screenOptions={{
          tabBarActiveTintColor: theme.tint,
          tabBarInactiveTintColor: theme.tabIconDefault,
          headerShown: false,
          tabBarButton: HapticTab,
          tabBarShowLabel: false,
        tabBarStyle: {
          position: 'absolute',
          left: HORIZONTAL_MARGIN,
          right: HORIZONTAL_MARGIN,
          bottom: BOTTOM_INSET,
          height: TAB_BAR_HEIGHT,
          backgroundColor: theme.card,
          borderTopWidth: 0,
          borderRadius: 28,
          elevation: 8,
          shadowColor: '#000',
          shadowOffset: { width: 0, height: 4 },
          shadowOpacity: isDark ? 0.4 : 0.12,
          shadowRadius: 12,
          paddingBottom: 0,
          paddingTop: 0,
          ...(Platform.OS === 'ios' && { paddingBottom: 0 }),
        },
        tabBarItemStyle: {
          paddingVertical: 12,
        },
      }}>
      <Tabs.Screen
        name="index"
        options={{
          title: 'Chat',
          tabBarButton: ChatTabButton,
          tabBarIcon: ({ color, focused }) => (
            <IconSymbol size={26} name={focused ? 'bubble.left.and.bubble.right.fill' : 'bubble.left.and.bubble.right'} color={color} />
          ),
        }}
      />
      <Tabs.Screen
        name="explore"
        options={{
          title: 'Explore',
          tabBarIcon: ({ color, focused }) => (
            <IconSymbol size={26} name={focused ? 'sparkles' : 'sparkles'} color={color} />
          ),
        }}
      />
        </Tabs>
      </SafeAreaView>
    </ChatActionsProvider>
  );
}
