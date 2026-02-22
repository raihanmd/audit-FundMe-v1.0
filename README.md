# FundMe v1.0 — Decentralized Crowdfunding & Celestial Rewards

## The Problem & Solution

**The Problem:** Traditional crowdfunding platforms often suffer from high fees, lack of transparency, and manual processes for closing campaigns or distributing rewards. Donors frequently have to "trust" that a project owner will follow through without any cryptographic guarantees.

**The Solution:** **FundMe v1.0** is a fully decentralized, autonomous crowdfunding protocol. It leverages smart contracts to ensure transparency, **Chainlink Oracles** for accurate USD-to-ETH price conversions, and **Chainlink Automation** to handle campaign finalization without human intervention. To top it off, donors receive unique **NFT Tier Rewards** stored on **IPFS**, providing immutable proof of support.

---

##  Architecture Diagram

<details>
<summary><b>Click to expand: Detailed Workflow Explanation</b></summary>

### 🔄 FundMe v1.0 Smart Contract Workflow

The contract follows a structured state-machine logic to ensure security, transparency, and automation. Below is the detailed breakdown of the campaign lifecycle:

#### **Phase 1: Initialization (Deployment & Setup)**

* **Initial Status:** `NOT_OPEN_YET`.
* **Owner Action:** Calls `openCampaign(uint256 targetUsd, uint256 deadline)`.
* **State Transition:** `NOT_OPEN_YET` ➔ **`OPEN`**.
* **Logic:** The owner defines the fundraising target (in USD) and the expiration time (timestamp).

#### **Phase 2: Active Funding & Rewards**

* **Status:** **`OPEN`**.
* **User Action:** Calls `fund()`.
* **Requirements:** Minimum donation equivalent to **$5 USD** (converted from ETH via **Chainlink Price Feed**).
* **NFT Tier Incentives:**
* Donations  entitle the user to a **Celestial Sentinel NFT** (Bronze, Silver, or Gold tier based on the amount).
* Users can call `claimRewardNft()` to mint their reward NFT.
* **Note:** Metadata and assets are stored on **IPFS**. Users can claim their NFT at any time (even after the campaign is closed) as long as the eligibility criteria were met during the funding phase.



#### **Phase 3: Threshold & Automation (Closing)**

* **Triggers:** Fundraising target is reached **OR** the deadline has passed.
* **Action:** **Chainlink Automation** (via `performUpkeep`) or a manual call to `closeCampaign()` by users/owner.
* **State Transition:** **`OPEN`** ➔ **`CLOSED`**.
* **Impact:** The `fund()` function is disabled, and the contract stops accepting new donations.

#### **Phase 4: Withdrawal & Finalization**

* **Status:** **`CLOSED`**.
* **Owner Action:** Calls `withdraw()` to transfer all collected funds to the owner's wallet.
* **Consequence:** If the owner fails to withdraw, funds remain locked in the contract, and a new round cannot be initiated.
* **State Transition:** Upon successful withdrawal, the status shifts from **`CLOSED`** ➔ **`FINALIZED`**.

#### **Phase 5: The Loop (New Round)**

* **Status:** **`FINALIZED`**.
* **Action:** The contract is now reset and ready for a new cycle. The owner can initiate a new fundraising round by calling `openCampaign()`, which moves the state back to **`OPEN`**.

</details>

![FundMe Workflow](./image/workflow-diagram.png)

---

##  Key Features

###  Oracle Integration (Chainlink Data Feeds)

The protocol uses Chainlink's decentralized oracle network to fetch the latest price of ETH. This ensures that the `$5 USD` minimum contribution is always accurate, regardless of market volatility.

###  Autonomous Execution (Chainlink Automation)

Forget manual withdrawals or closing scripts. The contract implements `AutomationCompatibleInterface`, allowing Chainlink nodes to trigger finalization logic as soon as `checkUpkeep` returns true.

###  Tiered NFT Rewards

Supporters aren't just names on a list; they are holders of **Celestial Sentinel NFTs**.

* **Bronze Tier:** Awarded for contributions of **$50+**.
* **Silver Tier:** Awarded for contributions of **$200+**.
* **Gold Tier:** Awarded for contributions of **$1000+**.
* *Note: Metadata is served via IPFS using standardized ERC-721 JSON schemas.*

### 🎨 Celestial Sentinel NFT Rewards

Donors who meet specific thresholds are eligible to claim exclusive NFTs. These assets are stored on **IPFS** and represent your contribution tier:

| Bronze Tier ($50+) | Silver Tier ($200+) | Gold Tier ($1000+) |
| :---: | :---: | :---: |
| ![Bronze NFT](./image/BronzeSurfer.jpeg) | ![Silver NFT](./image/SilverSurfer.jpeg) | ![Gold NFT](./image/goldenSurfer.jpeg) |
| *The Initiator* | *The Guardian* | *The Celestial Sentinel* |


Every NFT is minted with a unique URI pointing to an IPFS-hosted JSON. Here is an example of the Gold Tier metadata:

```JSON
{
  "name": "FundMe Gold Tier — Celestial Sentinel",
  "description": "Awarded to supporters who have contributed a total of at least $1000. The Gold Sentinel is a cosmic guardian forged from eternal liquid gold, symbolizing trust and early commitment to the FundMe protocol.",
  "image": "ipfs://bafkreibocribsdyf63cmpzxbl4nyrlntq4rcal6qaj5djr3mbzl7h5wc7m",
  "attributes": [
    { "trait_type": "Tier", "value": "Gold" },
    { "trait_type": "Contribution Level", "value": "$1000+" },
    { "trait_type": "Material", "value": "Liquid Gold" },
    { "trait_type": "Aura", "value": "Solar Flare" },
    {
      "display_type": "boost_percentage",
      "trait_type": "Support Power",
      "value": 25
    },
    {
      "display_type": "number",
      "trait_type": "Generation",
      "value": 1
    }
  ]
}
```

---

### 📊 Test Coverage Report

We aim for high security and robustness. Below is the current coverage report generated via Foundry:

![Forge Coverage](./image/coverage-report.png)

* **Core Logic (`FundMe.sol`):** 100% Branch Coverage.
* **Fuzz Testing:** Integrated via `Handler.t.sol`.

---

###  Deployment Details

The FundMe v1.0 smart contract is deployed and verified on the **Sepolia Testnet**. You can track the transactions and contract state via Etherscan:

| Contract | Network | Address |
| :--- | :--- | :--- |
| **FundMe (Core)** | Sepolia | [`0xb449e5a68680c3e2688a7fd87918117AD777908d`](https://sepolia.etherscan.io/address/0xb449e5a68680c3e2688a7fd87918117ad777908d) |
| **FundMeNFT (Rewards)** | Sepolia | [`0x284e2a4792F6a1b2Cfc26DdC4340946481E49FDA`](https://sepolia.etherscan.io/token/0x284e2a4792f6a1b2cfc26ddc4340946481e49fda) |

> **Note:** Ensure your wallet is connected to the Sepolia Network to interact with these contracts.

---

## 🛠 Quick Start

### Prerequisites

* [Foundry](https://www.google.com/search?q=https://book.getfoundry.sh/getting-started/installation) installed.
* A wallet with Sepolia ETH and LINK tokens.

### Installation

```bash
git clone https://github.com/your-username/fundme-v1
cd fundme-v1
forge install

```

### Build & Test

```bash
# Compile the contracts
make build

# Run unit tests
make test

# Run a gas snapshot to compare efficiency
forge snapshot

```

### Deployment (Sepolia Testnet)

Ensure your `.env` is configured with `PRIVATE_KEY` and `RPC_URL`.

```bash
make deploy-sepolia

```

### Interaction

```bash
# To fund the contract
make fund

# To claim your NFT reward
make claimNFT

```

---

##  Lessons Learned 

During the development of **v1.0**, a critical challenge was identified regarding **IPFS Data Availability**. Initial deployments showed "blank" images in MetaMask despite valid metadata.

**The fix:** We implemented a "Gateway Seeding" strategy, ensuring CIDs were propagated across multiple public gateways (`dweb.link`, `ipfs.io`) before minting. This confirmed that while the blockchain is instant, decentralized storage requires a "warming up" period for global caching.

---

### 👨‍💻 Author

**Berry**

