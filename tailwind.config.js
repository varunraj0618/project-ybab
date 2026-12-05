/** @type {import('tailwindcss').Config} */
export default {
  content: ['./index.html', './src/**/*.{ts,tsx}'],
  theme: {
    extend: {
      colors: {
        night: { DEFAULT: '#101119', 2: '#171824', glass: '#292A3B' },
        ivory: '#F8F6FF',
        mist: '#D0CDDF',
        lavender: '#C8B5FA',
        mint: '#A8E1C5',
        honey: '#F6D49E',
        rose: '#F1AEB8',
        sky: '#AFCBEA',
      },
      fontFamily: {
        sans: ['-apple-system', 'BlinkMacSystemFont', '"SF Pro Text"', '"SF Pro Display"', 'Inter', '"Segoe UI"', 'Roboto', 'system-ui', 'sans-serif'],
      },
      borderRadius: { glass: '24px', '4xl': '28px' },
      boxShadow: {
        glow: '0 0 0 1px rgba(200,181,250,.55), 0 0 28px rgba(200,181,250,.35)',
        soft: '0 10px 30px rgba(0,0,0,.35)',
      },
    },
  },
  plugins: [],
};
