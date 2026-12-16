using UnityEngine;

namespace WinterTruck
{
    public sealed class TruckCameraFollow : MonoBehaviour
    {
        [SerializeField] private Transform target;
        [SerializeField] private Vector3 offset = new Vector3(0f, 5f, -9f);
        [SerializeField, Min(0.1f)] private float smoothSpeed = 5f;
        [SerializeField, Min(0.1f)] private float lookHeight = 1.5f;

        public void SetTarget(Transform newTarget) => target = newTarget;

        private void LateUpdate()
        {
            if (target == null)
                return;

            Vector3 desiredPosition = target.TransformPoint(offset);
            transform.position = Vector3.Lerp(transform.position, desiredPosition, smoothSpeed * Time.deltaTime);

            Vector3 lookPoint = target.position + Vector3.up * lookHeight;
            transform.rotation = Quaternion.Slerp(
                transform.rotation,
                Quaternion.LookRotation(lookPoint - transform.position),
                smoothSpeed * Time.deltaTime);
        }
    }
}
