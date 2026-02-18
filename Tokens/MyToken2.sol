//SPDX-License-Identifier: MIT

pragma solidity ^0.8.0;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract MyToken is ERC20 {
    uint8 private _decimals;

    constructor(uint8 decimals_) ERC20("UnitedStatesDollarToken", "USDT") {
        _decimals = decimals_;
        _mint(msg.sender, 10000 * 10 ** _decimals);
    }

    function decimals() public view virtual override returns (uint8) {
        return _decimals;
    }

    function mint(address to, uint256 amount) external {
        _mint(to, amount);
    }


}