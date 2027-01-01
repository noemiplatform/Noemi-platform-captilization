# Noemi Platform Capitalization

Proprietary software owned by Lashawn Spencer and Justine Spencer, owners of Noemi Platform Capitalization.

All rights reserved. See [LICENSE.md](LICENSE.md) for the licensing terms.

## MyToken deployment

Deploy `MyToken` with two valid, non-zero wallet addresses: the primary owner and co-owner. The contract will reject `0x0` for either address.

## Bank integration

The bank must be a deployed smart contract that:

- Implements `receiveRewards() external payable`.
- Implements ERC-165 `supportsInterface(bytes4 interfaceId)` and reports support for the `IRewardReceiver` interface ID (`bytes4(keccak256("receiveRewards()"))`).

The owner or co-owner sets the bank through `setBank(bankAddress)`. Setting an EOA or a contract that does not report support for the receiver interface is rejected. `withdrawRewards(amount)` is available only to the owner or co-owner and transfers ETH by calling `receiveRewards()` on the configured bank. If the receiver call reverts or otherwise fails, the whole withdrawal reverts and the ETH stays in `MyToken`.

This check confirms that the bank contract reports the expected interface; it cannot guarantee that the bank records, retains, or forwards funds correctly after accepting them. Verify and audit the bank contract before configuring it. The bank's `receiveRewards()` implementation must be payable and should account for the received ETH.

## Proxy and upgrades

The current `MyToken` implementation is not proxy upgradeable. It uses the non-upgradeable ERC7984 implementation and a constructor, so it must not be deployed behind a UUPS proxy. UUPS requires a compatible upgradeable ERC7984 implementation, initializer-based setup, and authorization controls for upgrades. Those changes require a separate implementation and testing before deployment. Deploying a new implementation does not automatically migrate ETH or confidential token state from an existing contract.
