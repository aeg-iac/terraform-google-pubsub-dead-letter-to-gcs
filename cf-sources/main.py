
from datetime import datetime
from typing import Any, Dict, Tuple
import json
import os

from dateutil.parser import parse as dateparse
from google.cloud.storage.blob import Blob
from google.cloud import storage


storage_client = storage.Client()
storage_bucket = storage_client.bucket(os.environ['GCS_BUCKET'])


def split_attrs(attributes: Dict[str, str]) -> Tuple[Dict[str, str], Dict[str, str]]:
    # List keys startswith CloudPubSubDeadLetter
    deadletter_attrs = {}
    attrs = {}
    for attr, value in attributes.items():
        if attr.startswith('CloudPubSubDeadLetter'):
            deadletter_attrs[attr] = value
        else:
            attrs[attr] = value
    return deadletter_attrs, attrs


def build_payload(event: Dict[str, Any]) -> Tuple[Blob, str]:
    try:
        deadletter_attrs, attrs = split_attrs(event['attributes'])
        published_at = dateparse(deadletter_attrs['CloudPubSubDeadLetterSourceTopicPublishTime'])
        # blob name will be:
        #  gs://{bucket}/{subscription}/{published_at}--{message_id}.json
        blob_name = f'{deadletter_attrs["CloudPubSubDeadLetterSourceSubscription"]}/{published_at.strftime("%Y-%m-%d-%H-%M-%S")}--{event["message_id"]}.json'
        blob = storage_bucket.blob(blob_name)

        payload = {'deadletter_attributes': deadletter_attrs,
                   'attributes': attrs,
                   'data': event['data']}
        return blob, json.dumps(payload)
    except Exception as err:
        print(f'ERROR: {err}')
        blob_name = f'_unknown_error/{datetime.now().strftime("%Y-%m-%d-%H-%M-%S")}.txt'
        blob = storage_bucket.blob(blob_name)
        return blob, json.dumps(event)


def main(event: Dict[str, Any], context: 'google.cloud.functions.Context'):
    """Triggered from a message on a Cloud Pub/Sub topic.

    event example
    {
        "attributes": {
            "CloudPubSubDeadLetterSourceDeliveryCount": "5",
            "CloudPubSubDeadLetterSourceSubscription": "my-subscription",
            "CloudPubSubDeadLetterSourceSubscriptionProject": "my-project",
            "CloudPubSubDeadLetterSourceTopicPublishTime": "2022-06-22T01:26:57.371+00:00",
            "googclient_schemaencoding": "JSON",
            "googclient_schemaname": "projects/my-project/schemas/my-schema",
            "my_custom_attr": "yes"
        },
        "data": "eyJoZWxsbyI6ICJ3b3JsZCJ9",
        "message_id": "4961763098874785",
        "publish_time": "2022-06-22T01:27:06.477Z"
    }
    """

    blob, str_payload = build_payload(event)
    if blob.exists():
        print(f'ERROR: Blob {blob.name} already exists')
    else:
        blob.upload_from_string(str_payload)
