using UnityEngine;
using UnityEngine.Events;

namespace WinterTruck
{
    [System.Serializable]
    public sealed class IntEvent : UnityEvent<int> { }

    /// <summary>
    /// Minimal prototype economy/session state.
    /// </summary>
    public sealed class GameSession : MonoBehaviour
    {
        [SerializeField, Min(0)] private int startingMoney = 1500;
        [SerializeField] private IntEvent onMoneyChanged;
        [SerializeField] private UnityEvent onDeliveryCompleted;

        public int Money { get; private set; }

        private void Awake()
        {
            Money = startingMoney;
            onMoneyChanged?.Invoke(Money);
        }

        public bool TrySpend(int amount)
        {
            if (amount < 0 || Money < amount)
                return false;

            Money -= amount;
            onMoneyChanged?.Invoke(Money);
            return true;
        }

        public void CompleteDelivery(int reward, string deliveryName)
        {
            if (reward < 0)
                return;

            Money += reward;
            onMoneyChanged?.Invoke(Money);
            onDeliveryCompleted?.Invoke();
            Debug.Log($"Delivery completed: {deliveryName}. Reward: {reward}. Balance: {Money}.");
        }
    }
}
