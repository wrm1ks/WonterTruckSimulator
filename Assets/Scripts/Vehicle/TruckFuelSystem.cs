using UnityEngine;

namespace WinterTruck
{
    /// <summary>
    /// Simple prototype fuel model. Fuel is consumed while the truck is moving.
    /// Attach to the truck root and tune values in the Inspector.
    /// </summary>
    public sealed class TruckFuelSystem : MonoBehaviour
    {
        [SerializeField, Min(1f)] private float tankCapacityLitres = 300f;
        [SerializeField, Min(0f)] private float litresPerSecondAtFullThrottle = 0.035f;
        [SerializeField, Min(0f)] private float startingFuelLitres = 220f;

        public float FuelLitres { get; private set; }
        public float Fuel01 => tankCapacityLitres <= 0f ? 0f : FuelLitres / tankCapacityLitres;
        public bool IsEmpty => FuelLitres <= 0.001f;

        private void Awake()
        {
            FuelLitres = Mathf.Clamp(startingFuelLitres, 0f, tankCapacityLitres);
        }

        public void Consume(float throttle01, float deltaTime)
        {
            if (deltaTime <= 0f || IsEmpty)
                return;

            float throttle = Mathf.Clamp01(throttle01);
            FuelLitres = Mathf.Max(0f, FuelLitres - litresPerSecondAtFullThrottle * throttle * deltaTime);
        }

        public float Refuel(float requestedLitres)
        {
            if (requestedLitres <= 0f)
                return 0f;

            float accepted = Mathf.Min(requestedLitres, tankCapacityLitres - FuelLitres);
            FuelLitres += accepted;
            return accepted;
        }
    }
}
