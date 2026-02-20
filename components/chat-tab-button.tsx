import { BottomTabBarButtonProps } from '@react-navigation/bottom-tabs';
import { PlatformPressable } from '@react-navigation/elements';
import * as Haptics from 'expo-haptics';
import React from 'react';
import { Alert, Platform } from 'react-native';

import { useChatActionsContext } from '@/contexts/chat-actions-context';

export function ChatTabButton(props: BottomTabBarButtonProps) {
  const { actions } = useChatActionsContext() ?? { actions: null };

  const onLongPress = React.useCallback(() => {
    if (Platform.OS === 'ios') {
      Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Medium);
    }

    Alert.alert('Chat', 'What would you like to do?', [
      {
        text: 'New conversation',
        onPress: () => actions?.startNewConversation?.(),
      },
      {
        text: 'Clear chat',
        onPress: () => actions?.clearChat?.(),
      },
      {
        text: 'Cancel',
        style: 'cancel',
      },
    ], { cancelable: true });
  }, [actions]);

  return (
    <PlatformPressable
      {...props}
      onLongPress={onLongPress}
      onPressIn={(ev) => {
        if (Platform.OS === 'ios') {
          Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Light);
        }
        props.onPressIn?.(ev);
      }}
    />
  );
}
