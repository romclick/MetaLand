// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/extensions/IERC20Metadata.sol";

contract CrowdfundingStore {
    struct PairAmount {
        uint256 buyAmount;
        uint256 sellAmount;
    }
    
    ///AMM 众筹池状态
    struct AMMState {
        uint256 receiveBuy;//  buytoken储备x
        uint256 receiveSell;// Selltoken储备y
        uint256 totalLP;//  LP总代比数量
        mapping(address => LP ) userLP;//LP余额
        bool isAMMInit;//是否初始化
    }
    mapping(address => AMMState) public ammState;//每个众筹池对应一个状态，支持合约升级

    address private _owner;
    mapping(address => PairAmount) totals;
    mapping(address => PairAmount) amounts;

    // 事件
    event Receive(address sender, string func);

    constructor() {
        _owner = msg.sender;
    }

    ///初始化AMM状态  众筹池上线时调用
    function initAMM(
        address pool, 
        uint256 initReceiveBuy, 
        uint256 initReceiveSell,
        address founder
    ) external onlyOwner {
        AMMState storage state = ammState[pool];
        require(!isAMMInit, "AMM 已完成初始化");

        require(buyToken.balanceof(address(this)) => initReceiveBuy, "Store合约buyToken不足");
        require(sellToken.balanceof(address(this)) => initReceiveSell, "Store合约sellToken不足");
        

        state.receiveBuy = initReceiveBuy;
        state.receiveSell = initReceiveSell;
        // 首次LP数量，即√K
        uint256 k = initReceiveBuy * initReceiveSell;
        state.totalLP = Math.sqrt(k);
        // 初始LP数量，从crowdfounding合约传入
        state.userLP[founder] = state.totalLP;

        state.isAMMInit = true;
    }

    ///更新储备量  only pool
    function updateReserves(address pool, uint256 newReceiveBuy, uint256 newReceiveSell) external {
        require(msg.sender == pool, "只有众筹池合约可调用");
        AMMState storage state = ammState[pool];
        require(state.isAMMInit, "众筹池尚未初始化");
        state.receiveBuy = newReceiveBuy;
        state.receiveSell = newReceiveSell;
    }


    ///LP接口操作
    function mintLP(address pool, address to, uint256 amount) external {
        require(msg.sender == pool, "只有众筹池合约可调用");
        AMMState storage state = ammState[pool];
        state.userLP[to] += amount;
        state.totalLP += amount;
    }

    function burnLP(address pool, address from, uint256 amount) external {
        require(msg.sender == pool, "只有众筹池合约可调用");
        AMMState storage state = ammState[pool];
        require(state.userLP[from] > amount, "LP余额不足")；
        state.userLP[from] -= amount;
        state.totalLP -= amount;
    }


    ///查询AMM状态接口
    function getAMMReserves(address pool) external view returns (uint256, uint256) {
        AMMState storage state == ammState[pool];
        return(state.receiveBuy, state.receiveSell);
    }

    function getUserLPBalance(address pool, address user) external view returns (uint256) {
        return ammState[pool].userLP[user];
    }

    function getTotalLP(address pool) external view returns (uint256) {
        return ammState[pool].totalLP;
    }



    function transfer(
        address _to,
        uint256 _amount
    ) public onlyOwner returns (bool) {
        (bool isSend, ) = _to.call{value: _amount}("");
        return isSend;
    }

    function transferToken(
        IERC20 _token,
        address _to,
        uint256 _amount
    ) public onlyOwner returns (bool) {
        return _token.transfer(_to, _amount);
    }

    function approveToken(
        IERC20 _token,
        address _to,
        uint256 _amount
    ) public onlyOwner returns (bool) {
        return _token.approve(_to, _amount);
    }

    function transferToLiquidity(
        address _router,
        IERC20 _tokenA,
        IERC20 _tokenB,
        uint256 _amountA,
        uint256 _amountB,
        bytes calldata _data,
        bool _isNative
    ) public onlyOwner returns (bool success, bytes memory result) {
        bool ok = _tokenA.approve(_router, _amountA);
        require(ok, "Approve sell token to router error");
        if (_isNative) {
            (success, result) = _router.call{value: _amountB}(_data);
        } else {
            ok = _tokenB.approve(_router, _amountB);
            require(
                ok,
                "An error occurred while sending the buy token to the router"
            );
            (success, result) = _router.call(_data);
        }
        return (success, result);
    }

    function getTotal(
        address _address
    ) public view onlyOwner returns (uint256, uint256) {
        return (totals[_address].buyAmount, totals[_address].sellAmount);
    }

    function addTotal(
        address _address,
        uint256 _buyAmount,
        uint256 _sellAmount
    ) public onlyOwner {
        totals[_address].buyAmount = totals[_address].buyAmount + _buyAmount;
        totals[_address].sellAmount = totals[_address].sellAmount + _sellAmount;
    }

    function subTotal(
        address _address,
        uint256 _buyAmount,
        uint256 _sellAmount
    ) public onlyOwner {
        totals[_address].buyAmount = totals[_address].buyAmount - _buyAmount;
        totals[_address].sellAmount = totals[_address].sellAmount - _sellAmount;
    }

    function getAmount(
        address _address
    ) public view onlyOwner returns (uint256, uint256) {
        return (amounts[_address].buyAmount, amounts[_address].sellAmount);
    }

    function addAmount(
        address _address,
        uint256 _buyAmount,
        uint256 _sellAmount
    ) public onlyOwner {
        amounts[_address].buyAmount = amounts[_address].buyAmount + _buyAmount;
        amounts[_address].sellAmount = amounts[_address].sellAmount + _sellAmount;
    }

    function subAmount(
        address _address,
        uint256 _buyAmount,
        uint256 _sellAmount
    ) public onlyOwner {
        amounts[_address].buyAmount = amounts[_address].buyAmount - _buyAmount;
        amounts[_address].sellAmount = amounts[_address].sellAmount - _sellAmount;
    }

    function owner() public view returns (address) {
        return _owner;
    }

    receive() external payable {
        emit Receive(msg.sender, "receive");
    }

    modifier onlyOwner() {
        require(msg.sender == _owner, "caller is not the owner account");
        _;
    }
}
