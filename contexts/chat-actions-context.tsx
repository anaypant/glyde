import React, { createContext, useCallback, useContext, useState } from 'react';

export type ChatActions = {
  startNewConversation: () => void;
  clearChat: () => void;
};

type ContextValue = {
  actions: ChatActions | null;
  setActions: (actions: ChatActions | null) => void;
};

const ChatActionsContext = createContext<ContextValue | null>(null);

export function ChatActionsProvider({ children }: { children: React.ReactNode }) {
  const [actions, setActions] = useState<ChatActions | null>(null);
  return (
    <ChatActionsContext.Provider value={{ actions, setActions }}>
      {children}
    </ChatActionsContext.Provider>
  );
}

export function useChatActionsContext() {
  const ctx = useContext(ChatActionsContext);
  if (!ctx) return null;
  return ctx;
}

export function useSetChatActions(actions: ChatActions | null) {
  const ctx = useChatActionsContext();
  ctx?.setActions(actions);
}
