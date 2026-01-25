# Zorkcoin Node - Comprehensive Technical Documentation

## Table of Contents

1. [Project Overview](#project-overview)
2. [Architecture & Components](#architecture--components)
3. [Detailed Technical Reference](#detailed-technical-reference)
4. [Beginner-Friendly Explanations](#beginner-friendly-explanations)
5. [Further Reading](#further-reading)

---

## Project Overview

**Zorkcoin** is a full blockchain node implementation that enables instant payments through a decentralized peer-to-peer network. The project is based on Litecoin Core (which itself derives from Bitcoin Core), with key modifications including a custom proof-of-work algorithm called **kHeavyHash** and support for **MWEB** (MimbleWimble Extension Blocks) for enhanced privacy.

### Core Purpose

Zorkcoin Network Node is the reference implementation of the Zorkcoin blockchain protocol. It provides a complete, self-contained node that:

- Maintains a full copy of the blockchain
- Validates and relays transactions and blocks
- Participates in the peer-to-peer network
- Provides RPC interfaces for mining and wallet operations
- Supports both transparent and confidential (MWEB) transactions

### Intended Users

- **Solo miners**: Individuals who want to mine blocks directly using their own node
- **Mining pool operators**: Pool software developers who need to integrate with Zorkcoin nodes via `getblocktemplate`
- **Full node operators**: Users who want to run a fully validating node for security and privacy
- **Wallet developers**: Developers building applications that need to interact with the Zorkcoin blockchain
- **Blockchain researchers**: Those studying blockchain protocols, consensus mechanisms, and privacy technologies

### High-Level How-It-Works

Zorkcoin Node operates as a full blockchain node in the Zorkcoin network:

1. **Network Participation**: Connects to other nodes via the Bitcoin P2P protocol, exchanging blocks, transactions, and network information
2. **Block Validation**: Validates all blocks and transactions according to consensus rules, including kHeavyHash proof-of-work verification
3. **Transaction Processing**: Maintains a mempool of unconfirmed transactions and includes them in blocks when mining
4. **Mining Support**: Provides `getblocktemplate` RPC for pool/miner software to obtain block templates, and `submitblock` to submit solved blocks
5. **MWEB Support**: Handles MimbleWimble Extension Blocks for confidential transactions, including peg-in/peg-out operations

### Key Features

- **kHeavyHash Proof-of-Work**: Custom ASIC-resistant hashing algorithm based on matrix multiplication and SHA-3
- **MWEB Integration**: Full support for MimbleWimble Extension Blocks enabling confidential transactions
- **Segregated Witness (Segwit)**: Support for BIP141 witness transactions
- **Taproot**: Support for BIP340-342 Schnorr signatures and Taproot
- **Standard Bitcoin P2P Protocol**: Compatible with Bitcoin/Litecoin network protocols
- **JSON-RPC Interface**: Complete RPC API for mining, wallet, and node operations
- **Multiple Networks**: Support for mainnet, testnet, and regtest modes

### Non-Goals

Zorkcoin Node is **not**:
- A mining pool server (it's a node that pools can connect to)
- A Stratum proxy or translator
- A lightweight SPV client
- A wallet application (though it includes wallet functionality)
- A mining software (it provides block templates, but doesn't perform hashing)

### Supported Networks

- **Mainnet**: Production network (port 24301)
- **Testnet**: Public testing network
- **Regtest**: Local testing network with instant block generation

### License & Repository

- **License**: MIT License (see [COPYING](COPYING))
- **Repository**: https://github.com/ZorkNetwork/zorkcoin
- **Website**: https://zorkcoin.com

---

## Architecture & Components

### System Architecture Overview

```
┌─────────────────────────────────────────────────────────────┐
│                    Zorkcoin Node Architecture                 │
└─────────────────────────────────────────────────────────────┘

┌──────────────┐         ┌──────────────┐         ┌──────────────┐
│   P2P Net    │◄────────┤  Net Proc    │────────►│  Validation  │
│  (net.cpp)   │         │(net_proc.cpp)│         │(validation.cpp)│
└──────────────┘         └──────────────┘         └──────────────┘
      │                          │                         │
      │                          │                         │
      ▼                          ▼                         ▼
┌──────────────┐         ┌──────────────┐         ┌──────────────┐
│   RPC API    │         │   Mempool    │         │   Chain DB   │
│  (rpc/*.cpp) │         │(txmempool.cpp)│         │  (txdb.cpp)   │
└──────────────┘         └──────────────┘         └──────────────┘
      │                          │                         │
      │                          │                         │
      ▼                          ▼                         ▼
┌──────────────┐         ┌──────────────┐         ┌──────────────┐
│   Miner      │         │   MWEB       │         │   Consensus  │
│ (miner.cpp)  │         │(mweb/*.cpp)  │         │  (pow.cpp)    │
└──────────────┘         └──────────────┘         └──────────────┘
      │                          │                         │
      └──────────────────────────┴─────────────────────────┘
                      │
                      ▼
              ┌──────────────┐
              │  kHeavyHash   │
              │(kheavyhash.cpp)│
              └──────────────┘
```

### Component Descriptions

#### 1. P2P Networking (`src/net.cpp`, `src/net_processing.cpp`)

**Purpose**: Manages peer connections and implements the Bitcoin P2P wire protocol.

**Responsibilities**:
- Establishing and maintaining connections to other nodes
- Sending and receiving protocol messages (version, verack, inv, getdata, block, tx, etc.)
- Managing connection lifecycle (connect, disconnect, ban)
- Peer discovery via DNS seeds and address relay

**Key Protocols**:
- **Version/Verack**: Initial handshake when connecting to peers
- **Addr/Addrv2**: Peer address discovery and relay (BIP155)
- **Inv/GetData**: Inventory announcement and data requests
- **Block/Tx**: Block and transaction relay
- **Headers**: Compact block header synchronization
- **Ping/Pong**: Connection keepalive

**Message Types Supported**:
```cpp
// From protocol.h
VERSION, VERACK, ADDR, ADDRV2, INV, GETDATA, 
BLOCK, TX, HEADERS, GETHEADERS, PING, PONG,
CMPCTBLOCK, BLOCKTXN, WTXIDRELAY,
MWEBHEADER, MWEBLEAFSET, GETMWEBUTXOS, MWEBUTXOS
```

**Configuration**:
- `-listen`: Enable incoming connections (default: true)
- `-port`: P2P port (mainnet: 24301)
- `-maxconnections`: Maximum peer connections (default: 125)
- `-addnode`: Manually add peer addresses

**Failure Modes**:
- Connection timeouts trigger peer disconnection
- Misbehaving peers are banned temporarily
- Network partitions cause temporary inability to sync

#### 2. Block Validation (`src/validation.cpp`)

**Purpose**: Validates blocks and transactions according to consensus rules.

**Responsibilities**:
- Verifying proof-of-work (kHeavyHash)
- Checking transaction validity (signatures, scripts, fees)
- Validating block structure (merkle root, coinbase, etc.)
- Enforcing consensus rules (block size, weight limits)
- Maintaining chain state and UTXO set

**Key Data Structures**:
```cpp
class CBlockIndex {
    uint256 hashBlock;
    uint256 hashPrev;
    int nHeight;
    uint32_t nBits;  // Difficulty target
    uint64_t nNonce;
    // ... chain work, chain state
};

class CBlock {
    CBlockHeader header;
    std::vector<CTransactionRef> vtx;
    MWEB::Block mweb_block;  // MWEB extension block
};
```

**Validation Steps**:
1. **Context-independent checks**: Block structure, merkle root, coinbase
2. **Proof-of-work**: Verify kHeavyHash meets difficulty target
3. **Transaction validation**: Script execution, signature verification
4. **Context-dependent checks**: Block height, previous block hash, difficulty adjustment
5. **MWEB validation**: If MWEB is active, validate extension block

**Configuration**:
- `-checkpoints`: Use checkpoints for faster initial sync
- `-checkmempool`: Validate mempool transactions on startup

#### 3. Mining (`src/miner.cpp`, `src/miner.h`)

**Purpose**: Constructs block templates for miners and validates submitted blocks.

**Responsibilities**:
- Creating block templates via `getblocktemplate` RPC
- Selecting transactions from mempool based on fee rate
- Constructing coinbase transaction
- Managing extranonce for pool mining
- Including MWEB transactions when active

**Block Assembly Process**:

```cpp
// Simplified block creation flow
1. BlockAssembler::CreateNewBlock(scriptPubKey)
   ├─ Reset block state
   ├─ Get previous block (chain tip)
   ├─ Set block version, time, difficulty
   ├─ AddPackageTxs()  // Select transactions from mempool
   │  └─ Sort by ancestor fee rate
   │  └─ Add transactions until block is full
   ├─ Create coinbase transaction
   │  └─ Include block height, extranonce
   │  └─ Calculate subsidy + fees
   ├─ Generate coinbase commitment (witness commitment)
   ├─ Calculate merkle root
   └─ Return CBlockTemplate
```

**Key Classes**:
```cpp
class BlockAssembler {
    // Selects transactions and builds blocks
    std::unique_ptr<CBlockTemplate> CreateNewBlock(const CScript& scriptPubKey);
};

struct CBlockTemplate {
    CBlock block;
    std::vector<CAmount> vTxFees;
    std::vector<int64_t> vTxSigOpsCost;
    std::vector<unsigned char> vchCoinbaseCommitment;
};
```

**Extranonce Handling**:
```cpp
void IncrementExtraNonce(CBlock* pblock, const CBlockIndex* pindexPrev, 
                         unsigned int& nExtraNonce) {
    // Updates coinbase scriptSig with height and extranonce
    // Recalculates merkle root
}
```

**MWEB Integration**:
- When MWEB is active, `mweb_miner` builds MWEB extension block
- Adds HogEx (integrating) transaction as final transaction
- MWEB data is serialized separately and appended to block

**Configuration**:
- `-blockmaxweight`: Maximum block weight (default: 4000000)
- `-blockmintxfee`: Minimum transaction fee rate

#### 4. Proof-of-Work (`src/pow.cpp`, `src/crypto/kheavyhash.cpp`)

**Purpose**: Implements kHeavyHash algorithm and difficulty adjustment.

**kHeavyHash Algorithm**:

kHeavyHash is a matrix-based hashing algorithm designed to be ASIC-resistant:

```cpp
// Simplified kHeavyHash process
1. Generate 64x64 matrix from seed (using XoShiRo256++)
   └─ Matrix must be full rank (invertible)
2. Hash block header (without time/nonce) → prePowHash
3. Initialize KHeavyHash with prePowHash as seed
4. Write: prePowHash || time || zero256 || nonce
5. Finalize:
   ├─ cSHAKE256("ProofOfWorkHash" || data) → hash_first
   ├─ Convert hash_first to 64-element vector (nibbles)
   ├─ Matrix multiplication: matrix × vector → product
   ├─ XOR: hash_first ⊕ product → hash_xored
   └─ cSHAKE256("HeavyHash" || hash_xored) → final hash
```

**Implementation**:
```cpp
uint256 CBlockHeader::GetPoWHash() const {
    // Get header hash with zero time/nonce
    uint256 prePowHash = GetPrePowBlockHeader().GetHash();
    
    // Initialize kHeavyHash with prePowHash as matrix seed
    KHeavyHash work = KHeavyHash(prePowHash);
    
    // Write: prePowHash || time || zero || nonce
    work.Write(prePowHash)
        .Write(time_span)
        .Write(uint256().ZERO)
        .Write(nonce_span);
    
    uint256 output;
    work.Finalize(output);
    return output;
}
```

**Difficulty Adjustment**:

Zorkcoin uses a modified Kimoto Gravity Well algorithm (from Litecoin):

- **Target spacing**: 2.5 minutes (150 seconds)
- **Adjustment interval**: 3.5 days (8064 blocks)
- **Limits**: Difficulty can change by max 4x per adjustment

```cpp
unsigned int GetNextWorkRequired(const CBlockIndex* pindexLast, 
                                 const CBlockHeader* pblock,
                                 const Consensus::Params& params) {
    // Adjust every 8064 blocks (3.5 days)
    if ((pindexLast->nHeight + 1) % params.DifficultyAdjustmentInterval() != 0) {
        return pindexLast->nBits;  // No change
    }
    
    // Go back 8064 blocks
    // Calculate actual timespan
    // Limit to 1/4 to 4x of target timespan
    // Adjust difficulty proportionally
}
```

**Configuration**:
- Difficulty adjusts automatically every 8064 blocks
- Testnet allows minimum difficulty blocks if >5 minutes since last block

#### 5. MWEB (MimbleWimble Extension Blocks) (`src/mweb/`)

**Purpose**: Implements confidential transactions via MimbleWimble Extension Blocks.

**What is MWEB?**:

MWEB is a privacy-enhancing technology that allows confidential transactions. Unlike regular transactions where amounts and addresses are visible on-chain, MWEB transactions hide:
- Transaction amounts (via Pedersen commitments)
- Recipient addresses (via stealth addresses)
- Transaction graph (via cut-through)

**Key Concepts**:

- **Peg-In**: Moving coins from transparent chain to MWEB
- **Peg-Out**: Moving coins from MWEB to transparent chain
- **HogEx (HogAddr Exchange)**: The integrating transaction that connects MWEB to the main chain
- **HogAddr**: Special address that holds all MWEB coins

**Block Structure with MWEB**:

```
Block:
├─ Block Header (standard)
├─ Transactions (transparent)
│  ├─ Coinbase
│  ├─ Regular transactions
│  └─ HogEx (final transaction, integrates MWEB)
└─ MWEB Extension Block
   ├─ MWEB Header
   ├─ Inputs (UTXOs being spent)
   ├─ Outputs (new UTXOs)
   ├─ Kernels (transaction proofs)
   └─ Leafset (UTXO set snapshot)
```

**Mining with MWEB**:

When MWEB is active (after block 2,217,600 on mainnet):

1. `getblocktemplate` includes `"mweb"` field in response
2. Pool/miner must include `"mweb"` in rules array
3. Node automatically builds MWEB block and HogEx transaction
4. When submitting solved block, append `0x01` + MWEB data to serialized block

**Example getblocktemplate with MWEB**:
```json
{
  "rules": ["segwit", "mweb"],
  "mweb": "8089de6f4c6806e610517acedc04c9eb1bbbfc1d44bf89cfc65958e7c9ea1380...",
  "transactions": [
    // ... regular transactions ...
    {
      "data": "...",
      "txid": "...",
      "hash": "...",
      // HogEx transaction (final one)
    }
  ]
}
```

**Configuration**:
- MWEB activates automatically at block height 2,217,600 (mainnet)
- No special configuration needed for mining

#### 6. RPC Interface (`src/rpc/`)

**Purpose**: Provides JSON-RPC API for external applications.

**Mining RPCs**:

- **`getblocktemplate`**: Returns block template for mining
  - Parameters: `template_request` (object with optional `rules` array)
  - Returns: Block template with transactions, coinbase value, target, etc.
  - See BIPs 22, 23, 9, 145

- **`submitblock`**: Submits a solved block
  - Parameters: `hexdata` (serialized block), `dummy` (optional)
  - Returns: `null` on success, error string on failure

- **`getmininginfo`**: Returns mining-related information
  - Returns: blocks, difficulty, network hashrate, etc.

- **`getnetworkhashps`**: Estimates network hashrate
  - Parameters: `nblocks` (default: 120), `height` (optional)

**Other Important RPCs**:

- **`generatetoaddress`**: Mine blocks immediately (regtest/testnet)
- **`getblock`**: Get block data
- **`getrawtransaction`**: Get transaction data
- **`sendrawtransaction`**: Broadcast transaction

**RPC Configuration**:
- `-server`: Enable RPC server (default: true for GUI, false for daemon)
- `-rpcuser`, `-rpcpassword`: Authentication
- `-rpcport`: RPC port (default: 24302)
- `-rpcallowip`: Allowed IP addresses

#### 7. Mempool (`src/txmempool.cpp`)

**Purpose**: Maintains unconfirmed transactions waiting to be included in blocks.

**Responsibilities**:
- Storing valid, unconfirmed transactions
- Tracking transaction dependencies (ancestors/descendants)
- Fee rate calculation and prioritization
- Transaction expiry (after 2 weeks by default)

**Transaction Selection for Blocks**:

The miner selects transactions based on:
1. **Ancestor fee rate**: Fee rate including all unconfirmed ancestors
2. **Block space**: Transactions must fit within block weight limit
3. **SigOp limits**: Signature operation limits
4. **Finality**: Transactions must be final (locktime satisfied)

**Configuration**:
- `-maxmempool`: Maximum mempool size in MB (default: 300)
- `-mempoolexpiry`: Transaction expiry in hours (default: 336 = 2 weeks)

---

## Detailed Technical Reference

### Proof-of-Work: kHeavyHash

#### Algorithm Specification

kHeavyHash is a matrix-based hashing function that combines:
- **cSHAKE256**: Customizable SHA-3 (Keccak) hash function
- **Matrix multiplication**: 64×64 matrix over GF(16)
- **XoShiRo256++**: Pseudo-random number generator for matrix generation

**Step-by-Step Process**:

1. **Matrix Generation**:
   ```cpp
   // Generate 64×64 matrix from seed
   XoShiRo256PlusPlus generator(seed);
   uint16_t matrix[64][64];
   do {
       for (i = 0; i < 64; i++) {
           for (j = 0; j < 64; j++) {
               matrix[i][j] = generator() & 0xF;  // 4-bit values
           }
       }
   } while (!IsFullRank(matrix));  // Must be invertible
   ```

2. **First Hash**:
   ```cpp
   // cSHAKE256("ProofOfWorkHash" || prePowHash || time || zero || nonce)
   cSHAKE256 hasher;
   hasher.Write("ProofOfWorkHash");
   hasher.Write(prePowHash);
   hasher.Write(time);
   hasher.Write(zero256);
   hasher.Write(nonce);
   uint8_t hash_first[32];
   hasher.Finalize(hash_first, 0x04);
   ```

3. **Matrix-Vector Multiplication**:
   ```cpp
   // Convert hash_first to 64-element vector (nibbles)
   uint16_t vector[64];
   for (i = 0; i < 32; i++) {
       vector[2*i] = hash_first[i] >> 4;
       vector[2*i+1] = hash_first[i] & 0xF;
   }
   
   // Matrix multiplication
   uint16_t product[64];
   for (i = 0; i < 64; i++) {
       uint16_t sum = 0;
       for (j = 0; j < 64; j++) {
           sum += matrix[i][j] * vector[j];
       }
       product[i] = sum >> 10;  // Right shift by 10 bits
   }
   ```

4. **XOR and Final Hash**:
   ```cpp
   // Convert product back to 32 bytes
   uint8_t hash_second[32];
   for (i = 0; i < 32; i++) {
       hash_second[i] = (product[2*i] << 4) | product[2*i+1];
   }
   
   // XOR
   uint8_t hash_xored[32];
   for (i = 0; i < 32; i++) {
       hash_xored[i] = hash_first[i] ^ hash_second[i];
   }
   
   // Final hash
   hasher.Reset();
   hasher.Write("HeavyHash");
   hasher.Write(hash_xored);
   uint8_t output[32];
   hasher.Finalize(output, 0x04);
   ```

#### Block Header Structure

```cpp
class CBlockHeader {
    int32_t nVersion;        // Block version (includes BIP9 bits)
    uint256 hashPrevBlock;  // Previous block hash
    uint256 hashMerkleRoot; // Merkle root of transactions
    uint64_t nTime;         // Block timestamp
    uint32_t nBits;         // Difficulty target (compact format)
    uint64_t nNonce;        // Nonce for proof-of-work
};
```

**Proof-of-Work Calculation**:
- Hash is computed over header with `nTime=0` and `nNonce=0` to get seed
- Then kHeavyHash is computed with actual time and nonce
- Result must be less than target specified by `nBits`

### Mining Protocol: getblocktemplate

#### Request Format

```json
{
  "mode": "template",           // Optional: "template" or "proposal"
  "capabilities": ["proposal"], // Optional: supported features
  "rules": ["segwit", "mweb"]   // Required for MWEB support
}
```

#### Response Format

```json
{
  "capabilities": ["proposal"],
  "version": 536870912,         // Block version
  "rules": ["csv", "segwit", "taproot", "mweb"],
  "vbavailable": {},             // Version bits available
  "vbrequired": 0,              // Version bits required
  "previousblockhash": "67eb60f6...",
  "transactions": [
    {
      "data": "02000000...",     // Serialized transaction (hex)
      "txid": "f6954353...",
      "hash": "5c5211ae...",     // Witness transaction hash
      "depends": [],             // Transaction dependencies
      "fee": 84371,              // Transaction fee (satoshis)
      "sigops": 21,              // Signature operations
      "weight": 1213             // Transaction weight
    }
  ],
  "coinbaseaux": {},
  "coinbasevalue": 1250084371,   // Coinbase reward + fees
  "longpollid": "67eb60f6...",   // For long polling
  "target": "000000031050...",   // Target hash (hex, little-endian)
  "mintime": 1648488758,         // Minimum valid block time
  "mutable": ["time", "transactions", "prevblock"],
  "noncerange": "00000000ffffffff",
  "sigoplimit": 80000,
  "sizelimit": 4000000,
  "weightlimit": 4000000,
  "curtime": 1648489088,         // Current time
  "bits": "1d031050",            // Difficulty target (compact)
  "height": 2273263,             // Block height
  "default_witness_commitment": "6a24aa21...",
  "mweb": "8089de6f4c6806e6..."  // MWEB data (if MWEB active)
}
```

#### Mining Workflow

1. **Pool requests block template**:
   ```bash
   zorkcoin-cli getblocktemplate '{"rules": ["segwit", "mweb"]}'
   ```

2. **Pool distributes work to miners**:
   - Extracts transactions, coinbase template
   - Sets extranonce for each miner
   - Calculates merkle root
   - Distributes: previous block hash, merkle root, target, time range

3. **Miners search for nonce**:
   - Iterate through nonce values
   - For each nonce, compute kHeavyHash
   - Check if hash < target

4. **Submit solved block**:
   ```bash
   zorkcoin-cli submitblock "serialized_block_hex"
   ```
   - If MWEB active: append `0x01` + MWEB data to block

### P2P Protocol Messages

#### Version Message

Establishes connection between peers:

```cpp
struct CMessageHeader {
    char pchMessageStart[4];  // Magic bytes: 0xf7, 0x1d, 0xdc, 0x3d (mainnet)
    char pchCommand[12];     // "version\0\0\0\0\0"
    uint32_t nMessageSize;
    uint8_t pchChecksum[4];
};

struct CVersionMessage {
    int32_t nVersion;           // Protocol version (70017)
    uint64_t nServices;         // Service flags (NODE_NETWORK, NODE_MWEB, etc.)
    int64_t nTime;              // Current time
    CAddress addrMe;            // Sender's address
    CAddress addrYou;           // Receiver's address
    uint64_t nNonce;            // Random nonce
    std::string strSubVer;      // User agent string
    int32_t nStartingHeight;    // Block height
    bool fRelay;                // Whether to relay transactions
};
```

#### Inventory (inv) Message

Announces available blocks/transactions:

```cpp
struct CInv {
    uint32_t type;   // MSG_TX, MSG_BLOCK, MSG_WTX, MSG_MWEB_BLOCK, etc.
    uint256 hash;    // Object hash
};
```

#### GetData Message

Requests specific blocks/transactions:

```cpp
// Same structure as inv, but requests data
// Types: MSG_BLOCK, MSG_TX, MSG_WITNESS_BLOCK, MSG_MWEB_BLOCK, etc.
```

#### Block Message

Serialized block data:

```cpp
// Serialization format:
// CBlockHeader (80 bytes)
// CompactSize (number of transactions)
// CTransaction[] (transactions)
// If MWEB active: 0x01 byte + MWEB::Block
```

### Configuration Reference

#### Key Configuration Options

**Network**:
- `-testnet`: Use testnet
- `-regtest`: Use regression test mode
- `-port=<port>`: P2P port (mainnet: 24301)
- `-rpcport=<port>`: RPC port (mainnet: 24302)

**Mining**:
- `-gen`: Generate blocks (regtest only)
- `-genproclimit=<n>`: Number of threads for mining
- `-blockmaxweight=<n>`: Maximum block weight

**RPC**:
- `-server`: Enable RPC server
- `-rpcuser=<user>`: RPC username
- `-rpcpassword=<pass>`: RPC password
- `-rpcallowip=<ip>`: Allowed RPC IP addresses

**Performance**:
- `-maxconnections=<n>`: Maximum peer connections
- `-maxmempool=<n>`: Maximum mempool size (MB)
- `-dbcache=<n>`: Database cache size (MB)

#### Example Configuration File

`~/.zorkcoin/zorkcoin.conf`:
```ini
# Network
testnet=0
port=24301
rpcport=24302

# RPC
server=1
rpcuser=myuser
rpcpassword=mypassword
rpcallowip=127.0.0.1

# Mining
blockmaxweight=4000000

# Performance
maxconnections=125
maxmempool=300
dbcache=450
```

### Running the Software

#### Building from Source

**Prerequisites**:
- C++17 compiler (GCC 8+, Clang 7+)
- Autotools (autoconf, automake, libtool)
- Boost libraries
- Berkeley DB
- OpenSSL
- See `doc/build-*.md` for platform-specific instructions

**Build Steps**:
```bash
./autogen.sh
./configure
make
sudo make install
```

#### Running a Node

**Start node**:
```bash
zorkcoind -daemon
```

**Check status**:
```bash
zorkcoin-cli getblockchaininfo
zorkcoin-cli getnetworkinfo
zorkcoin-cli getmininginfo
```

**Mine a block (regtest)**:
```bash
zorkcoin-cli -regtest generatetoaddress 1 $(zorkcoin-cli -regtest getnewaddress)
```

#### Connecting a Mining Pool

1. **Configure node**:
   ```ini
   server=1
   rpcuser=pooluser
   rpcpassword=poolpass
   rpcallowip=pool.server.ip
   ```

2. **Pool requests templates**:
   ```bash
   curl -u pooluser:poolpass \
     -d '{"jsonrpc":"1.0","id":"1","method":"getblocktemplate","params":[{"rules":["segwit","mweb"]}]}' \
     http://node.ip:24302
   ```

3. **Pool submits blocks**:
   ```bash
   curl -u pooluser:poolpass \
     -d '{"jsonrpc":"1.0","id":"1","method":"submitblock","params":["blockhex"]}' \
     http://node.ip:24302
   ```

### Monitoring & Metrics

#### RPC Commands for Monitoring

**Blockchain Status**:
- `getblockchaininfo`: Chain height, difficulty, chainwork
- `getblockcount`: Current block height
- `getbestblockhash`: Best block hash

**Network Status**:
- `getnetworkinfo`: Connection count, version, subversion
- `getpeerinfo`: Detailed peer information
- `getnettotals`: Bytes sent/received

**Mining Status**:
- `getmininginfo`: Blocks, difficulty, network hashrate
- `getnetworkhashps`: Estimated network hashrate
- `getblocktemplate`: Current block template

**Mempool Status**:
- `getmempoolinfo`: Mempool size, bytes, transactions
- `getrawmempool`: List of mempool transaction IDs

#### Logging

Logs are written to:
- `debug.log`: General debug information
- `db.log`: Database operations

Log levels (via `-debug=<category>`):
- `net`: Network messages
- `mempool`: Mempool operations
- `miner`: Mining operations
- `mweb`: MWEB operations
- `validation`: Block/transaction validation

---

## Beginner-Friendly Explanations

### What is Proof-of-Work?

**Proof-of-Work (PoW)** is a consensus mechanism that requires miners to solve a computationally difficult puzzle to create new blocks. In Zorkcoin, this puzzle involves finding a nonce (number used once) such that when the block header is hashed using kHeavyHash, the result is below a certain target value.

Think of it like a lottery: miners repeatedly try different nonce values (like buying lottery tickets), and when someone finds a nonce that produces a hash below the target (wins the lottery), they can create a block and receive a reward.

The difficulty adjusts automatically so that blocks are found approximately every 2.5 minutes, regardless of how much computing power is on the network.

### What is a Mining Pool and Why Do People Use Them?

A **mining pool** is a service that combines the hashing power of many individual miners to increase the chances of finding blocks. Instead of mining solo (where you might never find a block), miners contribute their hashing power to a pool and receive a share of the rewards proportional to their contribution.

**Why use a pool?**
- **Steady income**: Solo mining might take months or years to find a block, while pools pay out regularly
- **Reduced variance**: Pools smooth out the randomness of block discovery
- **Lower barrier to entry**: You don't need expensive equipment to participate

**How it works**:
1. Pool connects to a Zorkcoin node via `getblocktemplate`
2. Pool distributes work to miners (each miner gets a different extranonce)
3. Miners search for valid nonces
4. When a miner finds a valid share (lower difficulty than pool target), they submit it
5. When the pool finds a valid block (meets network difficulty), it submits to the node
6. Rewards are distributed to miners based on shares submitted

### What is the Stratum Protocol and Why Was It Created?

**Stratum** is a protocol used by mining pools to communicate with miners. However, Zorkcoin Node does **not** implement Stratum directly—it uses `getblocktemplate` instead.

**Why getblocktemplate instead of Stratum?**
- `getblocktemplate` is more flexible and allows pools to customize block construction
- It's the standard protocol used by Bitcoin Core and most modern cryptocurrencies
- Pools can implement Stratum on top of `getblocktemplate` to communicate with miners

**The relationship**:
```
Miners ←[Stratum]→ Mining Pool ←[getblocktemplate]→ Zorkcoin Node
```

The node provides block templates via `getblocktemplate`, the pool translates this to Stratum format for miners, and miners submit shares back through Stratum to the pool.

### What Does a "Share" Represent and Why is it Lower Difficulty Than a Real Block?

A **share** is a proof-of-work solution that meets the pool's difficulty target but not necessarily the network's difficulty target. Pools use lower difficulty for shares to:

1. **Provide frequent feedback**: Miners can submit shares every few seconds instead of waiting hours
2. **Prove contribution**: Shares demonstrate that miners are actually working
3. **Calculate rewards**: Pools use share counts to determine each miner's contribution

**Example**:
- Network difficulty might require a hash starting with 8 zeros: `00000000...`
- Pool share difficulty might require only 4 zeros: `0000...`
- A share proves the miner is working, but only a block (meeting network difficulty) earns rewards

### What is Extranonce and Why is it Important?

**Extranonce** is an additional nonce value embedded in the coinbase transaction that allows multiple miners to work on the same block template without conflicting.

**How it works**:
1. Pool gets a block template from the node
2. Pool assigns each miner a unique extranonce (e.g., miner 1 gets extranonce=1, miner 2 gets extranonce=2)
3. Each miner searches through the regular nonce space (0 to 2^32-1)
4. When a miner exhausts the nonce space, the pool increments their extranonce
5. This allows millions of miners to work in parallel on the same block

**Why it matters**:
- Without extranonce, all miners would be searching the same space and wasting work
- With extranonce, each miner has their own search space
- The extranonce changes the coinbase transaction, which changes the merkle root, which changes the block hash

### What is MWEB and How Does it Provide Privacy?

**MWEB (MimbleWimble Extension Blocks)** is a privacy technology that allows confidential transactions on the Zorkcoin blockchain.

**Regular transactions** (transparent):
- Everyone can see: sender addresses, receiver addresses, amounts
- Transaction graph is visible: you can trace coins from address to address

**MWEB transactions** (confidential):
- Amounts are hidden using **Pedersen commitments**: mathematical commitments that hide the value but allow verification
- Addresses are hidden using **stealth addresses**: one-time addresses that can't be linked to the recipient's main address
- Transaction graph is obscured using **cut-through**: intermediate transactions are removed, making it hard to trace coins

**How it works**:
1. User sends coins to MWEB (peg-in): transparent coins become confidential
2. User makes confidential transactions: amounts and recipients are hidden
3. User receives coins from MWEB (peg-out): confidential coins become transparent

**Privacy benefits**:
- **Fungibility**: All coins look the same, can't be blacklisted
- **Confidentiality**: Amounts and recipients are hidden
- **Scalability**: Cut-through reduces blockchain size

### What is a Coinbase Transaction?

The **coinbase transaction** is the first transaction in every block. It has special properties:

1. **No inputs**: Unlike regular transactions, it doesn't spend previous outputs
2. **Creates new coins**: It's the only way new Zorkcoin enters circulation
3. **Block reward**: Contains the block subsidy (currently 50 ZORK, halves every 840,000 blocks) plus transaction fees
4. **Block height**: Contains the block height in the scriptSig
5. **Extranonce**: Contains the extranonce for pool mining

**Example coinbase scriptSig**:
```
[block_height] [extranonce]
```

The coinbase output goes to the address specified by the miner/pool, typically controlled by the mining pool operator.

### What is a Merkle Root and Why is it Important?

A **Merkle root** is a cryptographic hash that represents all transactions in a block. It's computed by:

1. Hashing each transaction
2. Pairing transaction hashes and hashing them together
3. Repeating until one hash remains (the merkle root)

**Why it matters**:
- **Efficiency**: You can prove a transaction is in a block without downloading all transactions
- **Integrity**: Any change to any transaction changes the merkle root
- **SPV wallets**: Light clients can verify transactions belong to blocks using merkle proofs

**In mining**:
- Changing any transaction (including the coinbase via extranonce) changes the merkle root
- Changing the merkle root changes the block hash
- This is why extranonce works: it changes the coinbase, which changes the merkle root, which changes the block hash

---

## Further Reading

### Official Specifications

- **BIP 22**: [getblocktemplate - Fundamentals](https://github.com/bitcoin/bips/blob/master/bip-0022.mediawiki)
- **BIP 23**: [getblocktemplate - Pooled Mining](https://github.com/bitcoin/bips/blob/master/bip-0023.mediawiki)
- **BIP 9**: [Version bits with timeout and delay](https://github.com/bitcoin/bips/blob/master/bip-0009.mediawiki)
- **BIP 145**: [getblocktemplate Updates for Segwit](https://github.com/bitcoin/bips/blob/master/bip-0145.mediawiki)
- **BIP 155**: [addrv2 message](https://github.com/bitcoin/bips/blob/master/bip-0155.mediawiki)
- **BIP 339**: [WTXID-based transaction relay](https://github.com/bitcoin/bips/blob/master/bip-0339.mediawiki)

### MWEB Specifications

- **LIP-0002**: [MimbleWimble Extension Blocks - Consensus Rules](https://github.com/litecoin-project/lips/blob/master/lip-0002.mediawiki)
- **LIP-0003**: [MimbleWimble Extension Blocks - Transaction Format](https://github.com/litecoin-project/lips/blob/master/lip-0003.mediawiki)
- **LIP-0004**: [MimbleWimble Extension Blocks - Block Format](https://github.com/litecoin-project/lips/blob/master/lip-0004.mediawiki)
- **LIP-0006**: [MWEB Light Client Protocol](https://github.com/litecoin-project/lips/blob/master/lip-0006.mediawiki)

### Bitcoin P2P Protocol

- **Bitcoin Developer Reference**: [P2P Network](https://developer.bitcoin.org/reference/p2p_networking.html)
- **Bitcoin Wiki**: [Protocol Documentation](https://en.bitcoin.it/wiki/Protocol_documentation)

### Mining Resources

- **Stratum Protocol**: [Slush Pool Stratum Documentation](https://slushpool.com/help/manual/stratum-protocol)
- **Braiins Stratum V2**: [Stratum V2 Specification](https://braiins.com/stratum-v2)

### kHeavyHash

- **HeavyHash Algorithm**: See `src/crypto/kheavyhash.cpp` and `src/crypto/kheavyhash.h` for implementation
- **XoShiRo256++**: [Xoshiro256++ PRNG](https://prng.di.unimi.it/)

### Additional Documentation

- **Zorkcoin Documentation**: `doc/` directory in the repository
- **MWEB Mining Changes**: `doc/mweb/mining-changes.md`
- **Build Instructions**: `doc/build-*.md` (platform-specific)
- **Developer Notes**: `doc/developer-notes.md`

---

## Conclusion

This documentation provides a comprehensive overview of the Zorkcoin Node implementation, covering architecture, protocols, mining, and key concepts. For specific implementation details, refer to the source code in the `src/` directory. For questions or contributions, see [CONTRIBUTING.md](CONTRIBUTING.md) and join the developer Discord channel.

---

*Documentation generated for Zorkcoin Node. Last updated: 2024*


