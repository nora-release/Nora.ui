/// The code LobeHub UI's demos compare.
enum CodeDiffSample {
    static let oldUser = #"""
    function createUser(name) {
      return {
        id: Date.now(),
        name,
      };
    }

    const user = createUser('Ada');
    console.log(user);
    """#

    static let newUser = #"""
    interface User {
      id: number;
      name: string;
      createdAt: string;
    }

    function createUser(name: string): User {
      return {
        id: Date.now(),
        name,
        createdAt: new Date().toISOString(),
      };
    }

    const user = createUser('Ada');
    console.log(user.createdAt);
    """#

    static let oldApp = #"""
    import React from 'react';

    function App() {
      return (
        <div>
          <h1>Hello World</h1>
        </div>
      );
    }

    export default App;
    """#

    static let newApp = #"""
    import React, { useState } from 'react';

    function App() {
      const [count, setCount] = useState(0);

      return (
        <div>
          <h1>Hello World</h1>
          <p>Count: {count}</p>
          <button onClick={() => setCount(count + 1)}>
            Increment
          </button>
        </div>
      );
    }

    export default App;
    """#

    static let oldURL = #"""
    export const BASE_URL = 'https://api.example.com/v1';

    export const getProfileUrl = (id: string) => `${BASE_URL}/users/${id}`;
    """#

    static let newURL = #"""
    export const BASE_URL = 'https://api.example.com/v2';

    export const getProfileUrl = (id: string) => `${BASE_URL}/profiles/${id}`;
    """#

    static let utilsPatch = #"""
    --- a/src/utils.ts
    +++ b/src/utils.ts
    @@ -1,10 +1,15 @@
    -export function add(a, b) {
    -  return a + b;
    +export function add(a: number, b: number): number {
    +  if (typeof a !== 'number' || typeof b !== 'number') {
    +    throw new TypeError('Arguments must be numbers');
    +  }
    +  return a + b;
     }

    -export function subtract(a, b) {
    +export function subtract(a: number, b: number): number {
       return a - b;
     }
    +
    +export function multiply(a: number, b: number): number {
    +  return a * b;
    +}
    """#

    static let userPatch = #"""
    --- a/src/user.ts
    +++ b/src/user.ts
    @@ -1,7 +1,13 @@
    -export function formatUser(name) {
    -  return name.trim();
    +export interface User {
    +  id: string;
    +  name: string;
    +}
    +
    +export function formatUser(name: string): User {
    +  return { id: crypto.randomUUID(), name: name.trim() };
     }
     
    -export const user = formatUser('Ada');
    +export const user = formatUser('Ada');
    +console.log(user.id);
    """#

    static let oldList = (1 ... 40).map { "let value\($0) = \($0)" }.joined(separator: "\n")
    static let newList = (1 ... 40).map { $0 == 20 ? "let value20 = 200" : "let value\($0) = \($0)" }.joined(separator: "\n") + "\nlet value41 = 41"
}
