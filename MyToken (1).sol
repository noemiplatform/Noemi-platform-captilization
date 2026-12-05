// SPDX-License-Identifier: MIT
// Compatible with OpenZeppelin Confidential Contracts ^0.3.2
pragma solidity ^0.8.27;

import {ZamaEthereumConfig} from "@fhevm/solidity/config/ZamaConfig.sol";
import {euint64} from "@fhevm/solidity/lib/FHE.sol";
import {ERC7984} from "@openzeppelin/confidential-contracts/token/ERC7984/ERC7984.sol";

contract MyToken is ERC7984, ZamaEthereumConfig {
    constructor() ERC7984("MyToken", "MTK", "") {}
}
