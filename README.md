# Noemi Platform Capitalization

Proprietary software owned by Lashawn Spencer and Justine Spencer, owners of Noemi Platform Capitalization.

All rights reserved. See [LICENSE.md](LICENSE.md) for the licensing terms.

## Build and tests

This repository uses Hardhat 3, the Ethereum Solidity development framework (not Red Hat software), with Node.js 22 or later. FHEVM Solidity 0.9.1 and OpenZeppelin Confidential Contracts 0.3.2 remain pinned. The local Solidity compiler is pinned to 0.8.39 and targets Cancun.

```sh
npm install
npm run compile
npm test
```

The local tests exercise deployment-registry validation and history behavior. Compilation includes `MyToken`; these tests do not simulate encrypted FHE operations or a live Zama coprocessor. Do not treat them as FHEVM integration or production deployment verification.

## MyToken deployment

Deploy `MyToken` with two valid, non-zero wallet addresses: the primary owner and co-owner. The contract will reject `0x0` for either address.

## Bank integration

The bank must be a deployed smart contract that:

- Implements `receiveRewards() external payable`.
- Implements ERC-165 `supportsInterface(bytes4 interfaceId)` and reports support for the `IRewardReceiver` interface ID (`bytes4(keccak256("receiveRewards()"))`).

The owner or co-owner sets the bank through `setBank(bankAddress)`. Setting an EOA or a contract that does not report support for the receiver interface is rejected. `withdrawRewards(amount)` is available only to the owner or co-owner and transfers ETH by calling `receiveRewards()` on the configured bank. If the receiver call reverts or otherwise fails, the whole withdrawal reverts and the ETH stays in `MyToken`.

This check confirms that the bank contract reports the expected interface; it cannot guarantee that the bank records, retains, or forwards funds correctly after accepting them. Verify and audit the bank contract before configuring it. The bank's `receiveRewards()` implementation must be payable and should account for the received ETH.

A bank dashboard or banking API connection is not implemented yet. Add that only after the institution and its API are selected and agreements are signed. The intended dashboard should be read-only for balances and transaction/tax reporting; it must not receive authority to control contracts or move assets. Any API credentials should be stored in a private secret manager, never in this repository or on-chain.

`config/integrations.example.json` provides empty, provider-neutral fields for the bank API, Ethereum connection, and tax reporting to fill in later. It is a planning template only and is not loaded by the current application or contracts. Keep secrets in a secret manager and put only its private reference in configuration. The template explicitly disables bank transfer and contract-administration permissions.

## Deployment history

`DeploymentRegistry.sol` provides one append-only history per registry deployment/network. The owner or co-owner can register a deployed token and its configured bank, version, implementation address (zero for a direct deployment), code hash, chain ID, timestamp, predecessor, and associated wallet/contract addresses. Names and private associate details should not be placed on-chain.

`recordDeployment(...)` records an initial or independent deployment. After a successful replacement deployment or proxy upgrade, `recordUpgrade(...)` adds the successor record and marks the previous record superseded in the same registry transaction. The target token must have code and its `bank()` must match the validated bank contract. Record the chain transaction hash from the transaction receipt; a contract cannot store its own transaction hash during execution.

The registry preserves recorded metadata, but the owner/co-owner submissions are not an independent proof that the supplied implementation is active behind a proxy. The code hash is computed from the supplied implementation address (or token address for direct deployments). A reverted deployment/upgrade transaction cannot persist a registry entry; its failed receipt remains visible on the chain. Deploy a separate registry on each network whose history you want tracked.

## Sensitive records

This GitHub repository is public. Do not commit signed bank agreements, tax documents, private balances, credentials, private keys, identity records, or confidential collateral details here. Keep such materials in private, access-controlled off-chain storage. On-chain registry entries should contain only public contract/wallet addresses and deployment metadata; do not put private documents or their identifying details on-chain.

## Proxy and upgrades

The current `MyToken` implementation is not proxy upgradeable. It uses the non-upgradeable ERC7984 implementation and a constructor, so it must not be deployed behind a UUPS proxy. UUPS requires a compatible upgradeable ERC7984 implementation, initializer-based setup, and authorization controls for upgrades. Those changes require a separate implementation and testing before deployment. Deploying a new implementation does not automatically migrate ETH or confidential token state from an existing contract.
