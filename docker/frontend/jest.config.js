module.exports = {
  // Use Node.js environment for testing a Node.js/Express app
  testEnvironment: 'node',

  // Where to output coverage reports
  coverageDirectory: 'coverage',

  // Which files to collect coverage from
  collectCoverageFrom: [
    '*.js', // Include all JS files in root
    '!jest.config.js', // Exclude config files
    '!coverage/**' // Exclude coverage directory
  ],

  // Minimum coverage thresholds - tests will fail if below these percentages
  coverageThreshold: {
    global: {
      branches: 50, // 50% of code branches must be tested
      functions: 50, // 50% of functions must be tested
      lines: 50, // 50% of lines must be tested
      statements: 50 // 50% of statements must be tested
    }
  },

  // Pattern to find test files
  testMatch: [
    '**/__tests__/**/*.test.js' // Look for .test.js files in __tests__ folders
  ],

  // Show detailed test results
  verbose: true
};
