import numpy as np
import matplotlib.pyplot as plt
from scipy.stats import expon

# ASERT Difficulty Adjustment Algorithm Simulation for kHeavyHash Blockchain
# Ideal block time: 150 seconds (2.5 minutes)
# Baseline hashrate: 1 TH/s
# Potential large miner: 40 TH/s

TARGET_BLOCK_TIME = 150  # seconds
HALF_LIFE_SECONDS = 1.8 * 24 * 3600  # 2 days, as in Bitcoin Cash ASERT (common choice for good response vs stability)
RATE_CONSTANT = np.log(2) / HALF_LIFE_SECONDS

# Alternative half-lives to experiment with (uncomment to change)
# HALF_LIFE_SECONDS = 1 * 24 * 3600  # 1 day - faster response
# HALF_LIFE_SECONDS = 4 * 24 * 3600  # 4 days - slower, more damping

def simulate_asert(num_blocks=5000, hashrate_changes=None, plot=True):
    """
    Simulate block mining and ASERT difficulty adjustment.
    
    Parameters:
    - num_blocks: number of blocks to simulate
    - hashrate_changes: list of tuples (block_height, new_total_hashrate_THs)
    - plot: whether to plot results
    
    Returns:
    - block_times: list of actual block intervals (seconds)
    - difficulties: list of difficulty for each block
    - hashrates: list of hashrate at each block
    - timestamps: cumulative timestamps
    """
    if hashrate_changes is None:
        hashrate_changes = []
    
    # Initial setup
    initial_difficulty = 20.0  # Arbitrary units; adjusted so that 1 TH/s gives ~150s blocks
    current_difficulty = initial_difficulty
    current_time = 0.0
    current_hashrate = 20.0  # TH/s
    
    block_times = []
    difficulties = [current_difficulty]
    hashrates = [current_hashrate]
    timestamps = [0.0]
    
    # Sort hashrate changes by block height
    hashrate_changes.sort(key=lambda x: x[0])
    change_idx = 0
    
    for height in range(1, num_blocks + 1):
        # Update hashrate if at change point
        while change_idx < len(hashrate_changes) and hashrate_changes[change_idx][0] == height:
            current_hashrate = hashrate_changes[change_idx][1]
            change_idx += 1
        
        # Expected solve time = TARGET_BLOCK_TIME * difficulty / hashrate
        expected_mean = TARGET_BLOCK_TIME * current_difficulty / current_hashrate
        
        # Actual block interval: exponential distribution (PoW model)
        interval = expon.rvs(scale=expected_mean)
        
        # ASERT adjustment (relative form, per-block)
        exponent = RATE_CONSTANT * (interval - TARGET_BLOCK_TIME)
        current_difficulty *= np.exp(exponent)
        
        # Record
        current_time += interval
        block_times.append(interval)
        difficulties.append(current_difficulty)
        hashrates.append(current_hashrate)
        timestamps.append(current_time)
    
    if plot:
        fig, axs = plt.subplots(4, 1, figsize=(12, 10), sharex=True)
        
        axs[0].plot(hashrates)
        axs[0].set_ylabel("Hashrate (TH/s)")
        axs[0].set_title("Network Hashrate")
        
        axs[1].plot(difficulties)
        axs[1].set_ylabel("Difficulty (arb. units)")
        axs[1].set_title("Difficulty")
        
        axs[2].plot(block_times)
        axs[2].axhline(TARGET_BLOCK_TIME, color='r', linestyle='--', label=f'Target {TARGET_BLOCK_TIME}s')
        axs[2].set_ylabel("Block Interval (s)")
        axs[2].set_title("Block Times")
        axs[2].legend()
        
        # Moving average of block time (last 100 blocks)
        ma_window = 100
        ma = np.convolve(block_times, np.ones(ma_window)/ma_window, mode='valid')
        axs[3].plot(range(ma_window-1, num_blocks), ma)
        axs[3].axhline(TARGET_BLOCK_TIME, color='r', linestyle='--')
        axs[3].set_ylabel("Avg Block Time (s)")
        axs[3].set_xlabel("Block Height")
        axs[3].set_title(f"Moving Avg Block Time ({ma_window} blocks)")
        
        plt.tight_layout()
        plt.show()
    
    # Print summary stats for last half of simulation (steady state)
    mid = len(block_times) // 2
    recent_avg = np.mean(block_times[mid:])
    recent_std = np.std(block_times[mid:])
    print(f"Recent average block time: {recent_avg:.1f}s (±{recent_std:.1f}s)")
    
    return block_times, difficulties, hashrates, timestamps

# Example Scenarios

print("Scenario 1: Stable 1 TH/s baseline")
simulate_asert(num_blocks=5000)

print("\nScenario 2: Sudden 40x hashrate increase at block 1000 (40 TH/s joins)")
simulate_asert(num_blocks=6000, hashrate_changes=[(1000, 41.0)])  # 1 + 40

print("\nScenario 3: Large miner joins at 1000, leaves at 3000")
simulate_asert(num_blocks=8000, hashrate_changes=[(1000, 41.0), (3000, 1.0)])

print("\nScenario 4: Multiple oscillations - join/leave repeatedly")
simulate_asert(num_blocks=10000, hashrate_changes=[(1000, 41.0), (2000, 1.0), (3000, 41.0), (4000, 1.0)])

print("\nScenario 5: Gradual ramp-up of large miner (e.g., over many blocks)")
# Simulate partial power: add 4 TH/s every 500 blocks up to 40
changes = [(500 + 500*i, 1.0 + 4*(i+1)) for i in range(10)]
simulate_asert(num_blocks=7000, hashrate_changes=changes)
