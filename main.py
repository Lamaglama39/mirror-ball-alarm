import time
import hashlib
import hmac
import base64
import requests
import json
import os


def lambda_handler(event, context):
    token = os.environ.get('SWITCHBOT_TOKEN')
    secret = os.environ.get('SWITCHBOT_SECRET')
    device_id = os.environ.get('DEVICE_ID')

    command = event.get('command', 'turnOn')
    nonce = ''

    try:
        t = int(round(time.time() * 1000))
        string_to_sign = '{}{}{}'.format(token, t, nonce)
        string_to_sign = bytes(string_to_sign, 'utf-8')
        secret_bytes = bytes(secret, 'utf-8')
        sign = base64.b64encode(
            hmac.new(secret_bytes, msg=string_to_sign, digestmod=hashlib.sha256).digest())

        headers = {
            'Authorization': token,
            't': str(t),
            'sign': str(sign, 'utf-8'),
            'nonce': nonce,
            'Content-Type': 'application/json'
        }

        payload = {
            "command": command,
            "commandType": "command"
        }

        url = f'https://api.switch-bot.com/v1.1/devices/{device_id}/commands'
        response = requests.post(url, headers=headers,
                                 data=json.dumps(payload))

        if response.status_code == 200:
            response_data = response.json()

            return {
                'statusCode': 200,
                'body': json.dumps({
                    'message': f'コマンド "{command}" が正常に送信されました',
                    'device_id': device_id,
                    'switchbot_response': response_data,
                    'success': True
                }, ensure_ascii=False)
            }
        else:
            return {
                'statusCode': response.status_code,
                'body': json.dumps({
                    'message': f'HTTPエラーが発生しました: {response.status_code}',
                    'error': response.text,
                    'success': False
                }, ensure_ascii=False)
            }

    except requests.exceptions.RequestException as e:
        return {
            'statusCode': 500,
            'body': json.dumps({
                'message': 'リクエストに失敗しました',
                'error': str(e),
                'success': False
            }, ensure_ascii=False)
        }

    except Exception as e:
        return {
            'statusCode': 500,
            'body': json.dumps({
                'message': '予期しないエラーが発生しました',
                'error': str(e),
                'success': False
            }, ensure_ascii=False)
        }
