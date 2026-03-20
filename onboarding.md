# Protocol Security Review Questions

## Basic Info

| Protocol Name                                | FundMe v1.0 — Decentralized Crowdfunding & Celestial Rewards |
| -------------------------------------------- | ------------------------------------------------------------ |
| Website                                      | Not specified                                                |
| Link To Documentation                        | README.md                                                    |
| Key Point of Contact (Name, Email, Telegram) | Berry (Author)                                               |
| Link to Whitepaper, if any (optional)        | None                                                         |

## Code Details

| Link to Repo to be audited                              | https://github.com/uncleBerry/FundMe-v1.0/tree/cc06172ede346cf94f44780a267e7a6c95a7e64c |
| ------------------------------------------------------- | --------------------------------------------------------------------------------------- |
| Commit hash                                             | cc06172ede346cf94f44780a267e7a6c95a7e64c                                                |
| Number of Contracts in Scope                            | 6                                                                                       |
| Total SLOC for contracts in scope                       | 351 lines                                                                               |
| Complexity Score                                        | Medium                                                                                  |
| How many external protocols does the code interact with | 2 (Chainlink, OpenZeppelin)                                                             |
| Overall test coverage for code under audit              | ~97% (core logic)                                                                       |

### In Scope Contracts

```
src/
├── FundMe.sol              # Main crowdfunding contract with Chainlink integration
├── FundMeRewardNft.sol     # ERC-721 NFT rewards contract
├── PriceConverter.sol      # ETH to USD price conversion utility
├── CampaignLifeCycle.sol   # Campaign state management enum
├── CampaignClosedReason.sol # Campaign closure reasons enum
└── NftTier.sol            # NFT tier definitions enum
```

## Protocol Details

Tell us a little bit about your protocol.

**FundMe v1.0** is a fully decentralized, autonomous crowdfunding protocol that leverages smart contracts to ensure transparency, Chainlink Oracles for accurate USD-to-ETH price conversions, and Chainlink Automation to handle campaign finalization without human intervention. Donors receive unique NFT Tier Rewards stored on IPFS, providing immutable proof of support.

| Current Status                                                      | Deployed on Sepolia Testnet                                                                                       |
| ------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------- |
| Is the project a fork of the existing protocol                      | No                                                                                                                |
| Specify protocol (only if Yes for prev question)                    | N/A                                                                                                               |
| Does the project use rollups?                                       | No                                                                                                                |
| Will the protocol be multi-chain?                                   | Not specified                                                                                                     |
| Specify chain(s) on which protocol is/ would be deployed            | Sepolia (current)                                                                                                 |
| Does the protocol use external oracles?                             | Yes (Chainlink Price Feeds)                                                                                       |
| Does the protocol use external AMMs?                                | No                                                                                                                |
| Does the protocol use zero-knowledge proofs?                        | No                                                                                                                |
| Which ERC20 tokens do you expect to interact with smart contracts   | ETH (via price feed)                                                                                              |
| Which ERC721 tokens do you expect to interact with smart contracts? | FundMeRewardNft (Celestial Sentinel NFTs)                                                                         |
| Are ERC777 tokens expected to interact with protocol?               | No                                                                                                                |
| Are there any off-chain processes (keeper bots etc.)                | Yes (Chainlink Automation)                                                                                        |
| If yes to the above, please explain                                 | Chainlink Automation triggers campaign finalization via `performUpkeep` when target is reached or deadline passes |

## Protocol Risks

Tell us what you consider acceptable risks. We will ignore evaluating some risks based on this feedback.

| Should we evaluate risks related to centralization?                          | Yes                    |
| ---------------------------------------------------------------------------- | ---------------------- |
| Should we evaluate the risks of rogue protocol admin capturing user funds?   | Yes                    |
| Should we evaluate risks related to deflationary/ inflationary ERC20 tokens? | No                     |
| Should we evaluate risks due to fee-on-transfer tokens?                      | No                     |
| Should we evaluate risks due to rebasing tokens?                             | No                     |
| Should we evaluate risks due to the pausing of any external contracts?       | Yes                    |
| Should we evaluate risks associated with external oracles (if they exist)?   | Yes                    |
| Should we evaluate risks related to blacklisted users for specific tokens?   | No                     |
| Is the code expected to comply with any specific EIPs?                       | Yes                    |
| If yes for the above, please share the EIPs                                  | ERC-721 (NFT standard) |

## Known Issues

Protocol devs are already aware of & working on the following issues and/or consider them acceptable risks.

| Issue #1 | IPFS Data Availability - Initial deployments showed "blank" images in MetaMask despite valid metadata. Fixed with "Gateway Seeding" strategy to propagate CIDs across multiple public gateways before minting. |
| -------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |

## Previous Audits and Reports

Please share existing audit reports.

| How many previous audits | 0   |
| ------------------------ | --- |
| Link to Audit Report(s)  | N/A |

## Resources

Resources that can help us understand protocol better.

### Flow Charts / Design Docs

- Workflow diagram available in README.md showing the 5-phase campaign lifecycle (Initialization → Active Funding → Threshold & Automation → Withdrawal & Finalization → New Round)

### Explainer Videos

- None

### Articles / Blogs

- None

## The Rekt Test

1. Do you have all actors, roles, and privileges documented? - Partially documented in README
2. Do you keep documentation of all the external services, contracts, and oracles you rely on? - Yes (Chainlink Price Feeds, Chainlink Automation, OpenZeppelin)
3. Do you have a written and tested incident response plan? - Not specified
4. Do you document the best ways to attack your system? - Not specified
5. Do you perform identity verification and background checks on all employees? - Not specified
6. Do you have a team member with security defined in their role? - Not specified
7. Do you require hardware security keys for production systems? - Not specified
8. Does your key management system require multiple humans and physical steps? - Not specified
9. Do you define key invariants for your system and test them on every commit? - Not specified
10. Do you use the best automated tools to discover security issues in your code? - Yes (Foundry with fuzz testing)
11. Do you undergo external audits and maintain a vulnerability disclosure or bug bounty program? - Not specified
12. Have you considered and mitigated avenues for abusing users of your system? - Not specified

## Post Deployment Planning

1. Are you planning on using a bug bounty program? Which one/where? - Not specified
2. What is your monitoring solution? What are you monitoring for? - Not specified
3. Who is your incident response team? - Not specified
