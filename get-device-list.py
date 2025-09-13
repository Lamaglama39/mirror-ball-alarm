import time
import hashlib
import hmac
import base64
import requests

token = ''
secret = ''
nonce = ''

t = int(round(time.time() * 1000))
string_to_sign = '{}{}{}'.format(token, t, nonce)

string_to_sign = bytes(string_to_sign, 'utf-8')
secret = bytes(secret, 'utf-8')

sign = base64.b64encode(
    hmac.new(secret, msg=string_to_sign, digestmod=hashlib.sha256).digest())
print('Authorization: {}'.format(token))
print('t: {}'.format(t))
print('sign: {}'.format(str(sign, 'utf-8')))
print('nonce: {}'.format(nonce))

headers = {
    'Authorization': token,
    't': str(t),
    'sign': str(sign, 'utf-8'),
    'nonce': nonce,
    'Content-Type': 'application/json'
}

try:
    response = requests.get(
        'https://api.switch-bot.com/v1.1/devices', headers=headers)
    print(f'Status Code: {response.status_code}')
    print(f'Response: {response.text}')
except requests.exceptions.RequestException as e:
    print(f'Request failed: {e}')
