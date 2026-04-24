import json
import boto3
import os
import uuid

def lambda_handler(event, context):
    endpoint_url = os.environ.get('LOCALSTACK_HOSTNAME')
    final_url = f"http://{endpoint_url}:4566" if endpoint_url else "http://localhost:4566"

    dynamodb = boto3.resource('dynamodb', endpoint_url=final_url, region_name='ap-southeast-1')
    table = dynamodb.Table('NotesTable')

    if isinstance(event.get('body'), str):
        body = json.loads(event['body'])
    else:
        body = event.get('body', {})

    content = body.get('content', 'No content provided')
    note_id = str(uuid.uuid4())

    table.put_item(
        Item={
            'NoteId': note_id,
            'Content': content
        }
    )

    return {
        'statusCode': 200,
        'body': json.dumps({'message': 'Success', 'noteId': note_id})
    }