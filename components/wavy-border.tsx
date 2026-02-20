import Svg, { Defs, LinearGradient, Path, Stop } from 'react-native-svg';
import { useEffect } from 'react';
import { StyleSheet, View } from 'react-native';
import Animated, {
  useAnimatedProps,
  useSharedValue,
  withRepeat,
  withTiming,
} from 'react-native-reanimated';
import { useSafeAreaInsets } from 'react-native-safe-area-context';

const AnimatedPath = Animated.createAnimatedComponent(Path);

/** Subtle wave – keep small so the border doesn’t look busy */
const WAVE_AMPLITUDE = 1;
const WAVE_FREQ = 0.02;
const STROKE_WIDTH = 2;
/** Inset from each edge so the path + stroke never goes off screen */
const MIN_SAFE_INSET = 4;
/** Space above the tab bar so border doesn't overlap it */
const BOTTOM_INSET_ABOVE_TABS = 88;

const GRADIENT_ID = 'wavyBorderGradient';

type WavyBorderProps = {
  primaryColor: string;
  accentColor: string;
  width: number;
  height: number;
};

export function WavyBorder({ primaryColor, accentColor, width, height }: WavyBorderProps) {
  const insets = useSafeAreaInsets();
  const phase = useSharedValue(0);
  const bottomInset = insets.bottom + BOTTOM_INSET_ABOVE_TABS;
  const h = height - bottomInset;

  useEffect(() => {
    phase.value = withRepeat(
      withTiming(2 * Math.PI, { duration: 4000 }),
      -1,
      false
    );
  }, [phase]);

  const animatedProps = useAnimatedProps(() => {
    'worklet';
    const amp = WAVE_AMPLITUDE;
    const strokeHalf = STROKE_WIDTH / 2;
    const safeInset = Math.max(MIN_SAFE_INSET, amp + strokeHalf);
    const left = safeInset;
    const right = width - safeInset;
    const top = safeInset;
    const bottom = h - safeInset;

    if (right <= left || bottom <= top) return { d: '' };

    const freq = WAVE_FREQ;
    const p = phase.value;
    const steps = 32;
    const stepX = (right - left) / steps;
    const stepY = (bottom - top) / steps;
    const segments: string[] = [];
    const wave = (t: number) => amp * Math.sin(freq * t + p);

    const startX = left;
    const startY = top + wave(startX);
    segments.push(`M ${startX} ${startY}`);

    for (let i = 1; i <= steps; i++) {
      const x = left + i * stepX;
      segments.push(`L ${x} ${top + wave(x)}`);
    }
    for (let i = 1; i <= steps; i++) {
      const y = top + i * stepY;
      segments.push(`L ${right + wave(y)} ${y}`);
    }
    for (let i = 1; i <= steps; i++) {
      const x = right - i * stepX;
      segments.push(`L ${x} ${bottom + wave(x)}`);
    }
    for (let i = 1; i <= steps; i++) {
      const y = bottom - i * stepY;
      segments.push(`L ${left + wave(y)} ${y}`);
    }
    segments.push(`L ${startX} ${startY}`);
    return { d: segments.join(' ') };
  });

  const safeInset = Math.max(MIN_SAFE_INSET, WAVE_AMPLITUDE + STROKE_WIDTH / 2);
  const minSize = safeInset * 2 + 1;
  if (width < minSize || h < minSize) return null;

  return (
    <View
      style={[
        styles.wrapper,
        {
          width,
          height: h,
          top: 0,
          left: 0,
        },
      ]}
      pointerEvents="none"
    >
      <Svg width={width} height={h} style={StyleSheet.absoluteFill}>
        <Defs>
          <LinearGradient
            id={GRADIENT_ID}
            x1={0}
            y1={0}
            x2={width}
            y2={h}
            gradientUnits="userSpaceOnUse"
          >
            <Stop offset="0%" stopColor={primaryColor} stopOpacity={0.95} />
            <Stop offset="50%" stopColor={accentColor} stopOpacity={0.95} />
            <Stop offset="100%" stopColor={primaryColor} stopOpacity={0.95} />
          </LinearGradient>
        </Defs>
        <AnimatedPath
          animatedProps={animatedProps}
          fill="none"
          stroke={`url(#${GRADIENT_ID})`}
          strokeWidth={STROKE_WIDTH}
          strokeLinecap="round"
          strokeLinejoin="round"
        />
      </Svg>
    </View>
  );
}

const styles = StyleSheet.create({
  wrapper: {
    position: 'absolute',
    overflow: 'hidden',
  },
});
