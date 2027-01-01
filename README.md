# Noemi Platform Capitalization

Proprietary software owned by Lashawn Spencer and Justine Spencer, owners of Noemi Platform Capitalization.

All rights reserved. See [LICENSE.md](LICENSE.md) for the licensing terms.

## What this project does

This repository contains Solidity contracts for a confidential ERC-7984 token and an on-chain registry that records token deployments and successor deployments. `MyToken` uses owner and co-owner roles to manage its optional reward receiver and send ETH rewards to that receiver. `DeploymentRegistry` stores deployment metadata, validates the configured token bank receiver, and tracks predecessor/successor records.

The repository also includes an example configuration describing intended Ethereum and financial-institution connection settings. It is not consumed by a running application: there is currently no dashboard, bank API adapter, vault, or operational integration here. The example settings do not enforce permissions, connect to a bank, or enable reporting. This code should not be treated as a complete banking or capitalization platform.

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

## Core Ethereum connection and financial institutions

Ethereum is the platform's core ledger connection, independent of which financial institution is selected. `config/integrations.example.json` has first-class fields for the Ethereum provider, network, chain ID, token address, and deployment registry. Financial institutions are configured separately in `financialInstitutions.connections`, so the institution can be selected or changed without handing it control of the Ethereum contracts.

Only the primary owner or co-owner may establish, change, or switch an institution connection. A connected institution may disconnect only its own connection; it cannot connect a replacement institution or disconnect another connection. Lifecycle changes should be audit-logged. Institution access is read-only by default for balances, transactions, and tax reporting; institutions cannot submit transactions or administer contracts. The Ethereum connection and contract owner/co-owner retain control.

This repository does not yet include a dashboard or a running bank/Ethereum API adapter. The example configuration records the intended connection permissions but is not loaded or enforced by a running application. Provider, network, institution API, reporting, and agreement details must be selected and implemented before operational use. Do not enter credentials, private keys, or account details in this public repository.

## On-chain bank reward receiver

The optional reward receiver set on `MyToken` is a separate smart-contract integration from a financial institution's off-chain API. The receiver must:

- Implement `receiveRewards() external payable`.
- Implement ERC-165 `supportsInterface(bytes4 interfaceId)` and report support for the `IRewardReceiver` interface ID (`bytes4(keccak256("receiveRewards()"))`).

The owner or co-owner sets the receiver through `setBank(bankAddress)`. Setting an EOA or a contract that does not report support for the receiver interface is rejected. `withdrawRewards(amount)` is available only to the owner or co-owner and transfers ETH by calling `receiveRewards()` on the configured receiver. If the receiver call reverts or otherwise fails, the whole withdrawal reverts and the ETH stays in `MyToken`.

This check confirms that the receiver contract reports the expected interface; it cannot guarantee that the receiver records, retains, or forwards funds correctly after accepting them. Verify and audit the receiver contract before configuring it. Its `receiveRewards()` implementation must be payable and should account for the received ETH.

## Deployment history

`DeploymentRegistry.sol` provides one append-only history per registry deployment/network. The owner or co-owner can register a deployed token and its configured bank, version, implementation address (zero for a direct deployment), code hash, chain ID, timestamp, predecessor, and associated wallet/contract addresses. Names and private associate details should not be placed on-chain.

`recordDeployment(...)` records an initial or independent deployment. After a successful replacement deployment or proxy upgrade, `recordUpgrade(...)` adds the successor record and marks the previous record superseded in the same registry transaction. The target token must have code and its `bank()` must match the validated bank contract. Record the chain transaction hash from the transaction receipt; a contract cannot store its own transaction hash during execution.

The registry preserves recorded metadata, but the owner/co-owner submissions are not an independent proof that the supplied implementation is active behind a proxy. The code hash is computed from the supplied implementation address (or token address for direct deployments). A reverted deployment/upgrade transaction cannot persist a registry entry; its failed receipt remains visible on the chain. Deploy a separate registry on each network whose history you want tracked.

## Sensitive records

This GitHub repository is public. Do not commit signed bank agreements, tax documents, private balances, credentials, private keys, identity records, or confidential collateral details here. Keep such materials in private, access-controlled off-chain storage. On-chain registry entries should contain only public contract/wallet addresses and deployment metadata; do not put private documents or their identifying details on-chain.

## Private data compartment

The private data compartment must be separate from this public code repository—not a private file, branch, issue, or commit in this repository. Store credentials and confidential financial/tax records in an encrypted vault or private data service controlled by the company. Restrict access to the owners and explicitly authorized identities for the selected financial institution, require strong authentication, keep access logs, and revoke the institution's access when no longer needed. Give the institution only the specific read-only records it needs; never provide private keys, owner signing credentials, or contract-administration access.

No vault or bank access has been provisioned yet. The vault provider and bank identity/API must be selected before configuring that private connection. Keep the public repository limited to code and empty example settings; do not put real vault identifiers, secret references, credentials, or private records here.

## Proxy and upgrades

The current `MyToken` implementation is not proxy upgradeable. It uses the non-upgradeable ERC7984 implementation and a constructor, so it must not be deployed behind a UUPS proxy. UUPS requires a compatible upgradeable ERC7984 implementation, initializer-based setup, and authorization controls for upgrades. Those changes require a separate implementation and testing before deployment. Deploying a new implementation does not automatically migrate ETH or confidential token state from an existing contract.
