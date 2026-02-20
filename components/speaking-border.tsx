import { LinearGradient } from 'expo-linear-gradient';
import { useEffect } from 'react';
import { StyleSheet, View } from 'react-native';
import Animated, {
  useAnimatedStyle,
  useSharedValue,
  withRepeat,
  withTiming,
} from 'react-native-reanimated';
import { useSafeAreaInsets } from 'react-native-safe-area-context';

const EDGE_GLOW_SIZE = 56;
const CORNER_GLOW_SIZE = 72;
/** Space above the tab bar */
const BOTTOM_INSET_ABOVE_TABS = 88;

function hexToRgba(hex: string, alpha: number): string {
  const n = parseInt(hex.slice(1), 16);
  const r = (n >> 16) & 255;
  const g = (n >> 8) & 255;
  const b = n & 255;
  return `rgba(${r},${g},${b},${alpha})`;
}

type SpeakingBorderProps = {
  primaryColor: string;
  accentColor: string;
};

export function SpeakingBorder({ primaryColor, accentColor }: SpeakingBorderProps) {
  const insets = useSafeAreaInsets();
  const opacity = useSharedValue(0.35);
  const bottomInset = insets.bottom + BOTTOM_INSET_ABOVE_TABS;

  useEffect(() => {
    opacity.value = withRepeat(
      withTiming(0.65, { duration: 2000 }),
      -1,
      true
    );
  }, [opacity]);

  const animatedOpacity = useAnimatedStyle(() => ({ opacity: opacity.value }), []);

  const edgeColor = hexToRgba(accentColor, 0.28);
  const edgeTransparent = 'rgba(0,0,0,0)';
  const cornerColor = hexToRgba(primaryColor, 0.2);
  const cornerTransparent = 'rgba(0,0,0,0)';

  const wrapperStyle = {
    position: 'absolute' as const,
    top: 0,
    left: 0,
    right: 0,
    bottom: bottomInset,
    overflow: 'hidden' as const,
  };

  return (
    <View style={wrapperStyle} pointerEvents="none">
      {/* Top edge glow */}
      <Animated.View style={[styles.edgeGlow, styles.edgeTop, animatedOpacity]}>
        <LinearGradient
          colors={[edgeColor, edgeTransparent]}
          locations={[0, 1]}
          start={{ x: 0.5, y: 0 }}
          end={{ x: 0.5, y: 1 }}
          style={StyleSheet.absoluteFill}
        />
      </Animated.View>
      {/* Bottom edge glow */}
      <Animated.View style={[styles.edgeGlow, styles.edgeBottom, animatedOpacity]}>
        <LinearGradient
          colors={[edgeTransparent, edgeColor]}
          locations={[0, 1]}
          start={{ x: 0.5, y: 0 }}
          end={{ x: 0.5, y: 1 }}
          style={StyleSheet.absoluteFill}
        />
      </Animated.View>
      {/* Left edge glow */}
      <Animated.View style={[styles.edgeGlow, styles.edgeLeft, animatedOpacity]}>
        <LinearGradient
          colors={[edgeColor, edgeTransparent]}
          locations={[0, 1]}
          start={{ x: 0, y: 0.5 }}
          end={{ x: 1, y: 0.5 }}
          style={StyleSheet.absoluteFill}
        />
      </Animated.View>
      {/* Right edge glow */}
      <Animated.View style={[styles.edgeGlow, styles.edgeRight, animatedOpacity]}>
        <LinearGradient
          colors={[edgeTransparent, edgeColor]}
          locations={[0, 1]}
          start={{ x: 0, y: 0.5 }}
          end={{ x: 1, y: 0.5 }}
          style={StyleSheet.absoluteFill}
        />
      </Animated.View>

      {/* Corner glows (radial-like: gradient from corner inward) */}
      <Animated.View style={[styles.cornerGlow, styles.cornerTopLeft, animatedOpacity]}>
        <LinearGradient
          colors={[cornerColor, cornerTransparent]}
          locations={[0, 1]}
          start={{ x: 0, y: 0 }}
          end={{ x: 1, y: 1 }}
          style={StyleSheet.absoluteFill}
        />
      </Animated.View>
      <Animated.View style={[styles.cornerGlow, styles.cornerTopRight, animatedOpacity]}>
        <LinearGradient
          colors={[cornerColor, cornerTransparent]}
          locations={[0, 1]}
          start={{ x: 1, y: 0 }}
          end={{ x: 0, y: 1 }}
          style={StyleSheet.absoluteFill}
        />
      </Animated.View>
      <Animated.View style={[styles.cornerGlow, styles.cornerBottomLeft, animatedOpacity]}>
        <LinearGradient
          colors={[cornerColor, cornerTransparent]}
          locations={[0, 1]}
          start={{ x: 0, y: 1 }}
          end={{ x: 1, y: 0 }}
          style={StyleSheet.absoluteFill}
        />
      </Animated.View>
      <Animated.View style={[styles.cornerGlow, styles.cornerBottomRight, animatedOpacity]}>
        <LinearGradient
          colors={[cornerColor, cornerTransparent]}
          locations={[0, 1]}
          start={{ x: 1, y: 1 }}
          end={{ x: 0, y: 0 }}
          style={StyleSheet.absoluteFill}
        />
      </Animated.View>
    </View>
  );
}

const styles = StyleSheet.create({
  edgeGlow: {
    position: 'absolute',
    overflow: 'hidden',
  },
  edgeTop: {
    top: 0,
    left: 0,
    right: 0,
    height: EDGE_GLOW_SIZE,
  },
  edgeBottom: {
    bottom: 0,
    left: 0,
    right: 0,
    height: EDGE_GLOW_SIZE,
  },
  edgeLeft: {
    top: 0,
    bottom: 0,
    left: 0,
    width: EDGE_GLOW_SIZE,
  },
  edgeRight: {
    top: 0,
    bottom: 0,
    right: 0,
    width: EDGE_GLOW_SIZE,
  },
  cornerGlow: {
    position: 'absolute',
    width: CORNER_GLOW_SIZE,
    height: CORNER_GLOW_SIZE,
    overflow: 'hidden',
  },
  cornerTopLeft: {
    top: 0,
    left: 0,
  },
  cornerTopRight: {
    top: 0,
    right: 0,
  },
  cornerBottomLeft: {
    bottom: 0,
    left: 0,
  },
  cornerBottomRight: {
    bottom: 0,
    right: 0,
  },
});
