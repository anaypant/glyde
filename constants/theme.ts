/**
 * App color scheme: dark green theme (primary palette from design).
 * Light mode is derived from the same palette for consistency.
 */

import { Platform } from 'react-native';

// Core palette from design: text #dcdcdc, backgroundrgb(14, 14, 14), primary #009102, secondary #deffdc, accent #9dff3b
const dark = {
  text: '#dcdcdc',
  background: 'rgb(14, 14, 14)',
  primary: '#009102',
  secondary: '#deffdc',
  accent: '#9dff3b',
  tint: '#9dff3b',
  icon: '#9ba99a',
  tabIconDefault: '#6b7a6a',
  tabIconSelected: '#9dff3b',
  border: '#2a3329',
  card: 'rgb(14, 14, 14)',
} as const;

const light = {
  text: '#131313',
  background: '#deffdc',
  primary: '#009102',
  secondary: '#131313',
  accent: '#009102',
  tint: '#009102',
  icon: '#5a6b58',
  tabIconDefault: '#6b7a6a',
  tabIconSelected: '#009102',
  border: '#b8e0b6',
  card: '#c8ffc6',
} as const;

export const Colors = {
  light: {
    ...light,
  },
  dark: {
    ...dark,
  },
};

export const Fonts = Platform.select({
  ios: {
    /** iOS `UIFontDescriptorSystemDesignDefault` */
    sans: 'system-ui',
    /** iOS `UIFontDescriptorSystemDesignSerif` */
    serif: 'ui-serif',
    /** iOS `UIFontDescriptorSystemDesignRounded` */
    rounded: 'ui-rounded',
    /** iOS `UIFontDescriptorSystemDesignMonospaced` */
    mono: 'ui-monospace',
  },
  default: {
    sans: 'normal',
    serif: 'serif',
    rounded: 'normal',
    mono: 'monospace',
  },
  web: {
    sans: "system-ui, -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Helvetica, Arial, sans-serif",
    serif: "Georgia, 'Times New Roman', serif",
    rounded: "'SF Pro Rounded', 'Hiragino Maru Gothic ProN', Meiryo, 'MS PGothic', sans-serif",
    mono: "SFMono-Regular, Menlo, Monaco, Consolas, 'Liberation Mono', 'Courier New', monospace",
  },
});
