import type { Config } from 'tailwindcss';

const config: Config = {
  content: [
    './app/**/*.{ts,tsx}',
    './components/**/*.{ts,tsx}',
    './lib/**/*.{ts,tsx}',
  ],
  theme: {
    extend: {
      colors: {
        ink: '#050506',
        panel: '#0a0b0d',
        panelSoft: '#111217',
        stroke: '#24262b',
        glow: '#8ba2ff',
        accent: '#1dd1a1',
      },
      boxShadow: {
        soft: '0 10px 50px rgba(0,0,0,0.45)',
        glow: '0 0 0 1px rgba(139,162,255,0.25), 0 0 30px rgba(139,162,255,0.18)',
      },
    },
  },
  plugins: [],
};

export default config;
