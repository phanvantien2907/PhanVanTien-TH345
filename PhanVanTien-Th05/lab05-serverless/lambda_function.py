import json
import boto3
import os
import uuid

def lambda_handler(event, context):

    endpoint_url = os.environ.get('LOCALSTACK_HOSTNAME')
    final_url = f"http://{endpoint_url}:4566" if endpoint_url else "http://localhost:4566"

    dynamodb = boto3.resource(
        'dynamodb',
        endpoint_url=final_url,
        region_name='ap-southeast-1'
    )

    table_name = os.environ.get('TABLE_NAME', 'NotesTableTF')
    table = dynamodb.Table(table_name)

    # FIX parse body
    body = event.get('body', {})

    if isinstance(body, str):
        body = json.loads(body)

    content = body.get('content', 'No content')

    note_id = str(uuid.uuid4())

    table.put_item(
        Item={
            'NoteId': note_id,
            'Content': content
        }
    )

    return {
        'statusCode': 200,
        'body': json.dumps({
            'message': 'Success',
            'noteId': note_id
        })
    }