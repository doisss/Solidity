//SPDX-License-Identifier: MIT

pragma solidity ^0.8.30;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";


contract FaucetTip is ERC20 ("FaucetTipToken", "FTT") {

mapping (address => bool) public faucetClaimed;

uint faucetAmount;

mapping (address => uint) public tipsReceived;

function claimFaucet() public {
    require(faucetClaimed[msg.sender] == false);
    _mint(msg.sender, 100 * (10 ** 18));
    faucetClaimed[msg.sender] = true;

}

function sendTip(address author, uint amount) public {

    require(amount > 0 && author != address(0));

    _transfer(msg.sender, address(this), amount);

    tipsReceived[author] += amount;

    _transfer(address(this), author, amount);

}

function getTips(address author) public view returns (uint) {
    return tipsReceived[author];
}

}