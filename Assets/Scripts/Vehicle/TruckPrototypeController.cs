using UnityEngine;

namespace WinterTruck
{
    [RequireComponent(typeof(Rigidbody))]
    [RequireComponent(typeof(TruckFuelSystem))]
    public sealed class TruckPrototypeController : MonoBehaviour
    {
        [SerializeField, Min(0f)] private float acceleration = 9000f;
        [SerializeField, Min(0f)] private float reverseAcceleration = 4500f;
        [SerializeField, Min(0f)] private float steeringSpeed = 65f;
        [SerializeField, Min(0f)] private float maxSpeed = 22f;

        private Rigidbody body;
        private TruckFuelSystem fuel;
        private float throttleInput;
        private float steeringInput;

        private void Awake()
        {
            body = GetComponent<Rigidbody>();
            fuel = GetComponent<TruckFuelSystem>();
            body.mass = 6500f;
            body.drag = 0.15f;
            body.angularDrag = 2.5f;
            body.interpolation = RigidbodyInterpolation.Interpolate;
        }

        private void Update()
        {
            throttleInput = Input.GetAxisRaw("Vertical");
            steeringInput = Input.GetAxisRaw("Horizontal");
        }

        private void FixedUpdate()
        {
            if (fuel.IsEmpty)
                throttleInput = 0f;

            float speed = body.velocity.magnitude;
            if (speed < maxSpeed || throttleInput < 0f)
            {
                float force = throttleInput >= 0f ? acceleration : reverseAcceleration;
                body.AddForce(transform.forward * (throttleInput * force), ForceMode.Force);
            }

            if (Mathf.Abs(steeringInput) > 0.01f && body.velocity.sqrMagnitude > 0.5f)
            {
                float direction = Mathf.Sign(Vector3.Dot(body.velocity, transform.forward));
                float turn = steeringInput * steeringSpeed * direction * Time.fixedDeltaTime;
                body.MoveRotation(body.rotation * Quaternion.Euler(0f, turn, 0f));
            }

            fuel.Consume(Mathf.Abs(throttleInput), Time.fixedDeltaTime);
        }

        // These methods can be connected to mobile UI pointer down/up events later.
        public void SetThrottle(float value) => throttleInput = Mathf.Clamp(value, -1f, 1f);
        public void SetSteering(float value) => steeringInput = Mathf.Clamp(value, -1f, 1f);
    }
}
