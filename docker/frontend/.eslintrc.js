
// ESLint Configuration for Frontend

module.exports = {
  env: {
    node: true,
    es2021: true,
    jest: true
  },

  extends: 'standard',

  rules: {
    semi: ['error', 'always'], // REQUIRE semicolons at end of statements
    'space-before-function-paren': ['error', 'never'], // NO space before function parentheses
    'comma-dangle': ['error', 'only-multiline'] // Allow trailing commas in multi-line objects/arrays
  }
};
