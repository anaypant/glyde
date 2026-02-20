import { useEffect, useMemo, useRef, useState } from 'react';
import { Text, type TextProps, type StyleProp, type TextStyle } from 'react-native';
import Animated, { useAnimatedStyle, useSharedValue, withTiming } from 'react-native-reanimated';

const WORD_DELAY_MS_MIN = 50;
const WORD_DELAY_MS_MAX = 140;
const PAUSE_AFTER_PUNCT_MS = 120;
const TAIL_FADE_MS = 160;

function nextDelay(word: string): number {
  const punct = /[.!?;:]$/;
  if (punct.test(word.trim())) {
    return PAUSE_AFTER_PUNCT_MS + Math.random() * 60;
  }
  return WORD_DELAY_MS_MIN + Math.random() * (WORD_DELAY_MS_MAX - WORD_DELAY_MS_MIN);
}

function splitWords(text: string): string[] {
  return text.split(/(\s+)/).filter(Boolean);
}

type StreamingTextProps = TextProps & {
  text: string;
  stream?: boolean;
  style?: StyleProp<TextStyle>;
};

const AnimatedText = Animated.createAnimatedComponent(Text);

export function StreamingText({ text, stream = true, style, ...rest }: StreamingTextProps) {
  const words = useMemo(() => splitWords(text), [text]);
  const [visibleCount, setVisibleCount] = useState(stream ? 0 : words.length);
  const tailOpacity = useSharedValue(0.72);
  const scheduled = useRef<ReturnType<typeof setTimeout> | null>(null);

  useEffect(() => {
    if (!stream) {
      setVisibleCount(words.length);
      tailOpacity.value = withTiming(1, { duration: TAIL_FADE_MS });
      return;
    }
  }, [stream, words.length, tailOpacity]);

  useEffect(() => {
    if (!stream || visibleCount >= words.length) {
      tailOpacity.value = withTiming(1, { duration: TAIL_FADE_MS });
      return;
    }
    tailOpacity.value = 0.72;
    tailOpacity.value = withTiming(1, { duration: TAIL_FADE_MS });
    const delay = nextDelay(words[visibleCount] ?? '');
    scheduled.current = setTimeout(() => {
      scheduled.current = null;
      setVisibleCount((c) => Math.min(c + 1, words.length));
    }, delay);
    return () => {
      if (scheduled.current) clearTimeout(scheduled.current);
    };
  }, [stream, visibleCount, words, tailOpacity]);

  const tailStyle = useAnimatedStyle(() => ({ opacity: tailOpacity.value }), []);

  const visibleWords = words.slice(0, visibleCount);
  const stablePart = visibleWords.slice(0, -1).join('');
  const tailWord = visibleWords[visibleWords.length - 1];

  if (!stream) {
    return (
      <Text style={style} {...rest}>
        {text}
      </Text>
    );
  }

  if (visibleCount === 0) {
    return <Text style={style} {...rest} />;
  }

  return (
    <Text style={style} {...rest}>
      {stablePart}
      {tailWord != null && (
        <AnimatedText style={[style, tailStyle]}>{tailWord}</AnimatedText>
      )}
    </Text>
  );
}
