# Base64 String Decoder - Python

> Minimal Python script for decoding Base64-encoded UTF-8 strings using the standard library.

---

## Overview

This snippet decodes a Base64-encoded string into readable UTF-8 text without requiring any third-party packages.

- **Language:** Python 3
- **Dependencies:** None (uses the built-in `base64` module)

---

## Script

Save the following code as `decode_base64.py` and replace `"Code"` with your Base64 string:

```python
import base64

# Base64 string
s = "Code"  # your code here

decoded = base64.b64decode(s).decode("utf-8")
print("Base64 decoded:", decoded)
```

---

## Usage

Run the script from your terminal:

```bash
python3 decode_base64.py
```

### Example

Input string inside the script:

```python
s = "SGVsbG8sIFdvcmxkIQ=="
```

Output:

```text
Base64 decoded: Hello, World!
```

---

## How It Works

1. `import base64` - Loads Python's built-in Base64 encoding and decoding library.
2. `base64.b64decode(s)` - Decodes the Base64 input string into raw bytes.
3. `.decode("utf-8")` - Converts the resulting bytes into a UTF-8 text string.
4. `print(...)` - Displays the decoded output in the console.

---

## Notes

- Ensure the input string is valid Base64 with proper `=` padding when required, otherwise `binascii.Error` will be raised.
- If the decoded payload contains non-UTF-8 or binary data, remove `.decode("utf-8")` and handle the raw `bytes` object directly.