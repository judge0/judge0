declare function require(module: string): any;
const nameFromInput = require('fs').readFileSync(0, 'utf8').trim() || 'world';
console.log('hello, ' + nameFromInput);
