import {
  Alert,
  FlatList,
  KeyboardAvoidingView,
  Platform,
  Pressable,
  StyleSheet,
  TextInput,
  useWindowDimensions,
  View,
} from 'react-native';
import { useCallback, useEffect, useRef, useState } from 'react';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import {
  ExpoSpeechRecognitionModule,
  useSpeechRecognitionEvent,
} from 'expo-speech-recognition';

import { useChatActionsContext } from '@/contexts/chat-actions-context';
import { StreamingText } from '@/components/streaming-text';
import { ThemedText } from '@/components/themed-text';
import { ThemedView } from '@/components/themed-view';
import { WavyBorder } from '@/components/wavy-border';
import { Colors, Fonts } from '@/constants/theme';
import { useColorScheme } from '@/hooks/use-color-scheme';

const FLOATING_TAB_OFFSET = 96;
const PRESS_TO_SPEAK_FOOTER_HEIGHT = 64;
const LOWER_ZONE_HEIGHT_EXTRA = 100;

type MessageRole = 'user' | 'assistant';

type Message = {
  id: string;
  role: MessageRole;
  content: string;
};

const initialMessages: Message[] = [
  { id: '1', role: 'assistant', content: 'Hi. Tap the button below to speak, then tap again to stop.' },
];

function addUserAndAssistantReply(
  setMessages: React.Dispatch<React.SetStateAction<Message[]>>,
  userContent: string,
  theme: { text: string }
) {
  const userId = Date.now().toString();
  const assistantId = (Date.now() + 1).toString();
  setMessages((prev) => [
    ...prev,
    { id: userId, role: 'user', content: userContent },
  ]);
  setTimeout(() => {
    setMessages((prev) => [
      ...prev,
      { id: assistantId, role: 'assistant', content: 'Got it.' },
    ]);
  }, 400);
}

export default function ChatScreen() {
  const insets = useSafeAreaInsets();
  const { width, height } = useWindowDimensions();
  const colorScheme = useColorScheme();
  const theme = Colors[colorScheme ?? 'dark'];

  const [messages, setMessages] = useState<Message[]>(initialMessages);
  const [isSpeaking, setIsSpeaking] = useState(false);
  const [editingMessageId, setEditingMessageId] = useState<string | null>(null);
  const listRef = useRef<FlatList<Message>>(null);
  const chatActions = useChatActionsContext();
  const transcriptRef = useRef('');
  const pendingTranscriptCheckRef = useRef(false);

  const listBottomPadding = insets.bottom + FLOATING_TAB_OFFSET;

  const startNewConversation = useCallback(() => {
    setMessages(initialMessages);
    setIsSpeaking(false);
    setEditingMessageId(null);
    listRef.current?.scrollToOffset({ offset: 0, animated: true });
  }, []);
  const clearChat = useCallback(() => {
    setMessages(initialMessages);
    setIsSpeaking(false);
    setEditingMessageId(null);
    listRef.current?.scrollToOffset({ offset: 0, animated: true });
  }, []);

  const actionsRef = useRef({ startNewConversation, clearChat });
  actionsRef.current = { startNewConversation, clearChat };

  useEffect(() => {
    const setActions = chatActions?.setActions;
    if (!setActions) return;
    setActions({
      startNewConversation: () => actionsRef.current.startNewConversation(),
      clearChat: () => actionsRef.current.clearChat(),
    });
    return () => setActions(null);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  useSpeechRecognitionEvent('result', (event) => {
    const t = event.results?.[0]?.transcript;
    if (typeof t === 'string' && t.trim()) {
      transcriptRef.current = (transcriptRef.current + ' ' + t).trim();
    }
  });

  const startRecording = useCallback(async () => {
    const granted = await ExpoSpeechRecognitionModule.requestPermissionsAsync().then((r) => r.granted);
    if (!granted) {
      Alert.alert(
        'Microphone access',
        'Allow microphone access to use voice messages.',
        [{ text: 'OK' }]
      );
      return;
    }
    transcriptRef.current = '';
    setIsSpeaking(true);
    try {
      await ExpoSpeechRecognitionModule.start({
        lang: 'en-US',
        interimResults: true,
        continuous: true,
      });
    } catch {
      setIsSpeaking(false);
      Alert.alert('Speech recognition', 'Could not start. Please try again.', [{ text: 'OK' }]);
    }
  }, []);

  useSpeechRecognitionEvent('end', () => {
    if (!pendingTranscriptCheckRef.current) return;
    pendingTranscriptCheckRef.current = false;
    const transcript = transcriptRef.current.trim();
    if (transcript) {
      addUserAndAssistantReply(setMessages, transcript, theme);
    } else {
      Alert.alert(
        "We couldn't hear anything",
        'No speech was detected. Would you like to try again or send anyway?',
        [
          { text: 'Try again', onPress: () => startRecording() },
          {
            text: 'Send anyway',
            onPress: () => addUserAndAssistantReply(setMessages, '(No speech detected)', theme),
          },
          { text: 'Cancel', style: 'cancel' },
        ]
      );
    }
  });

  const handlePress = useCallback(async () => {
    if (isSpeaking) {
      pendingTranscriptCheckRef.current = true;
      try {
        await ExpoSpeechRecognitionModule.stop();
      } catch {
        pendingTranscriptCheckRef.current = false;
        const transcript = transcriptRef.current.trim();
        if (transcript) {
          addUserAndAssistantReply(setMessages, transcript, theme);
        } else {
          Alert.alert(
            "We couldn't hear anything",
            'No speech was detected. Would you like to try again or send anyway?',
            [
              { text: 'Try again', onPress: () => startRecording() },
              {
                text: 'Send anyway',
                onPress: () => addUserAndAssistantReply(setMessages, '(No speech detected)', theme),
              },
              { text: 'Cancel', style: 'cancel' },
            ]
          );
        }
      }
      setIsSpeaking(false);
      return;
    }
    await startRecording();
  }, [isSpeaking, theme, startRecording]);

  const commitEdit = useCallback((messageId: string, newContent: string) => {
    setMessages((prev) =>
      prev.map((m) => (m.id === messageId ? { ...m, content: newContent.trim() || m.content } : m))
    );
    setEditingMessageId(null);
  }, []);

  const lastUserMessageId = messages.length > 0
    ? [...messages].reverse().find((m) => m.role === 'user')?.id ?? null
    : null;

  const handleUserMessagePress = useCallback(
    (item: Message, index: number) => {
      if (item.role !== 'user') return;
      const isLastUserMessage = item.id === lastUserMessageId;
      if (!isLastUserMessage) return;

      const lastIdx = messages.length - 1;
      const lastMessage = messages[lastIdx];
      if (lastMessage?.role === 'assistant') {
        setMessages((prev) => prev.slice(0, -1));
      }
      setEditingMessageId(item.id);
    },
    [lastUserMessageId, messages]
  );

  const renderMessage = useCallback(
    ({ item, index }: { item: Message; index: number }) => {
      const isEditing = editingMessageId === item.id;

      return (
        <View style={[styles.messageBlock, item.role === 'user' && styles.messageBlockUser]}>
          {item.role === 'assistant' ? (
            <StreamingText
              text={item.content}
              stream
              style={[styles.messageText, { color: theme.text, fontFamily: Fonts.sans }]}
            />
          ) : isEditing ? (
            <TextInput
              style={[
                styles.messageText,
                styles.messageTextUser,
                styles.messageInput,
                { color: theme.secondary, fontFamily: Fonts.sans },
              ]}
              value={item.content}
              onChangeText={(text) => {
                setMessages((prev) =>
                  prev.map((m) => (m.id === item.id ? { ...m, content: text } : m))
                );
              }}
              onBlur={() => commitEdit(item.id, item.content)}
              onSubmitEditing={() => commitEdit(item.id, item.content)}
              multiline
              autoFocus
              blurOnSubmit
              selectTextOnFocus
            />
          ) : (
            <Pressable
              onPress={() => handleUserMessagePress(item, index)}
              style={styles.messagePressable}
            >
              <ThemedText
                style={[
                  styles.messageText,
                  styles.messageTextUser,
                  { color: theme.secondary, fontFamily: Fonts.sans },
                ]}
              >
                {item.content}
              </ThemedText>
            </Pressable>
          )}
        </View>
      );
    },
    [theme, editingMessageId, commitEdit, handleUserMessagePress]
  );

  const keyExtractor = useCallback((item: Message) => item.id, []);

  const renderFooter = useCallback(
    () => (
      <View style={styles.pressToSpeakFooter} pointerEvents="none">
        <ThemedText style={[styles.hint, { fontFamily: Fonts.rounded, color: theme.tabIconDefault }]}>
          {isSpeaking ? 'Press again to stop' : 'Press to speak'}
        </ThemedText>
      </View>
    ),
    [isSpeaking, theme.tabIconDefault]
  );

  const lowerZoneHeight = listBottomPadding + LOWER_ZONE_HEIGHT_EXTRA;

  return (
    <KeyboardAvoidingView
      style={styles.container}
      behavior={Platform.OS === 'ios' ? 'padding' : undefined}
      keyboardVerticalOffset={0}
    >
      <View style={[styles.container, isSpeaking && styles.containerOverflow, { paddingTop: insets.top }]}>
        <ThemedView style={StyleSheet.absoluteFill} />

        {isSpeaking && (
          <WavyBorder
            primaryColor={theme.primary}
            accentColor={theme.tint}
            width={width}
            height={height - insets.top}
          />
        )}

        <View style={styles.chatHeader} pointerEvents="none">
          <ThemedText
            style={[
              styles.chatHeaderText,
              { color: theme.primary, fontFamily: Fonts.rounded },
            ]}
          >
            Glyde by ACS
          </ThemedText>
        </View>

        <FlatList
          ref={listRef}
          data={messages}
          renderItem={renderMessage}
          keyExtractor={keyExtractor}
          ListFooterComponent={renderFooter}
          contentContainerStyle={[
            styles.listContent,
            { paddingTop: 24, paddingBottom: listBottomPadding },
          ]}
          showsVerticalScrollIndicator={false}
          scrollEnabled={!isSpeaking}
          onContentSizeChange={() => listRef.current?.scrollToEnd({ animated: true })}
          keyboardShouldPersistTaps="handled"
        />

        <Pressable
          style={[styles.lowerZone, { height: lowerZoneHeight }]}
          onPress={handlePress}
          accessibilityRole="button"
          accessibilityLabel={isSpeaking ? 'Press again to stop' : 'Press to speak'}
        />
      </View>
    </KeyboardAvoidingView>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
  },
  containerOverflow: {
    overflow: 'visible',
  },
  chatHeader: {
    paddingTop: 12,
    paddingBottom: 8,
    alignItems: 'center',
    justifyContent: 'center',
  },
  chatHeaderText: {
    fontSize: 14,
    letterSpacing: 0.8,
    fontWeight: '500',
  },
  listContent: {
    paddingHorizontal: 28,
  },
  messageBlock: {
    marginBottom: 24,
    maxWidth: '88%',
  },
  messageBlockUser: {
    alignSelf: 'flex-end',
    alignItems: 'flex-end',
  },
  messagePressable: {
    alignSelf: 'stretch',
  },
  messageText: {
    fontSize: 22,
    lineHeight: 32,
    textAlign: 'left',
  },
  messageTextUser: {
    textAlign: 'right',
  },
  messageInput: {
    padding: 0,
    minWidth: 120,
    minHeight: 32,
    textAlign: 'right',
  },
  pressToSpeakFooter: {
    paddingTop: 20,
    paddingBottom: 16,
    alignItems: 'center',
    justifyContent: 'center',
    minHeight: PRESS_TO_SPEAK_FOOTER_HEIGHT,
  },
  lowerZone: {
    position: 'absolute',
    bottom: 0,
    left: 0,
    right: 0,
  },
  hint: {
    fontSize: 15,
    letterSpacing: 0.3,
  },
  ctaPressed: {
    opacity: 0.9,
  },
});
