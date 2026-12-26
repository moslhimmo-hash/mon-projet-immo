/** @type {import('tailwindcss').Config} */
module.exports = {
  content: [
    "./App.{js,jsx,ts,tsx}",
    "./src/**/*.{js,jsx,ts,tsx}"
  ],
  presets: [require("nativewind/preset")],
  theme: {
    extend: {
      colors: {
        // Camaïeu bordeaux : remplace le bleu d'origine dans toute l'app
        blue: {
          50: "#fbf3f4", 100: "#f6e4e7", 200: "#ecc9d0", 300: "#dca1ae", 400: "#c4687e",
          500: "#a3394f", 600: "#8b2742", 700: "#721f37", 800: "#5e1a30", 900: "#4a1630",
        },
        // Gris chauds tirant vers le mauve, pour les textes et les fonds
        slate: {
          50: "#faf6f5", 100: "#f2e9e6", 200: "#e6d9d6", 300: "#d4c2c0", 400: "#9a7c86",
          500: "#7d5d69", 600: "#6b4a57", 700: "#523645", 800: "#3f2535", 900: "#2e1220",
        },
      },
    },
  },
  plugins: [],
}