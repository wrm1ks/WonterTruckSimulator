using UnityEngine;
using UnityEngine.Events;

namespace WinterTruck
{
    /// <summary>
    /// Place this trigger at a delivery location. A truck entering the zone
    /// can complete the delivery once.
    /// </summary>
    [RequireComponent(typeof(Collider))]
    public sealed class DeliveryPoint : MonoBehaviour
    {
        [SerializeField] private string deliveryName = "Forest depot";
        [SerializeField, Min(0)] private int reward = 500;
        [SerializeField] private UnityEvent onDeliveryCompleted;

        private bool completed;

        private void Reset()
        {
            GetComponent<Collider>().isTrigger = true;
        }

        private void OnTriggerEnter(Collider other)
        {
            if (completed || !other.GetComponentInParent<TruckMarker>())
                return;

            completed = true;
            GameSession session = FindFirstObjectByType<GameSession>();
            if (session != null)
                session.CompleteDelivery(reward, deliveryName);

            onDeliveryCompleted?.Invoke();
        }
    }
}
