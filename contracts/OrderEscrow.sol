// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;


/// @title Order and Escrow Contract for Blockchain E-Commerce
/// @notice Handles trustless order placement, payment escrow, delivery confirmation, dispute, and fund release


interface IProductRegistry {
    struct Product {
        uint256 id;
        address owner;
        string name;
        string description;
        string imageHash;
        string provenanceHash;
        uint256 priceWei;
        bool forSale;
        uint256 timestamp;
    }
    function getProduct(uint256 productId) external view returns (Product memory);
    function transferProductOwnership(uint256 productId, address newOwner) external;
    function updateProduct(
        uint256 productId,
        string calldata name,
        string calldata description,
        string calldata imageHash,
        string calldata provenanceHash,
        uint256 priceWei,
        bool forSale
    ) external;
}


contract OrderEscrow {
    enum OrderStatus { Created, Delivered, Disputed, Refunded, Completed }


    struct Order {
        uint256 id;
        uint256 productId;
        address buyer;
        address seller;
        uint256 value;
        OrderStatus status;
        uint256 timestamp;
    }


    uint256 public orderCount;
    mapping(uint256 => Order) public orders; // orderId => Order


    IProductRegistry public productRegistry; // Linked product registry contract


    // --- Events ---
    event OrderPlaced(uint256 indexed orderId, uint256 indexed productId, address indexed buyer, address seller, uint256 value);
    event DeliveryConfirmed(uint256 indexed orderId, address indexed buyer);
    event DisputeOpened(uint256 indexed orderId, address by);
    event Refunded(uint256 indexed orderId, address indexed buyer, uint256 value);
    event Released(uint256 indexed orderId, address indexed seller, uint256 value);
    event OrderCompleted(uint256 indexed orderId);


    // --- Constructor ---
    constructor(address productRegistryAddress) {
        require(productRegistryAddress != address(0), "Invalid product registry");
        productRegistry = IProductRegistry(productRegistryAddress);
    }


    // --- Core Functions ---


    /// @notice Place an order and lock payment in escrow
    function placeOrder(uint256 productId) external payable returns (uint256 orderId) {
        IProductRegistry.Product memory prod = productRegistry.getProduct(productId);


        require(prod.forSale, "Not for sale");
        require(msg.value == prod.priceWei, "Incorrect payment value");
        require(prod.owner != msg.sender, "Cannot buy your own product");


        orderCount += 1;
        orderId = orderCount;


        // Mark product as not for sale (prevents double-purchase)
        productRegistry.updateProduct(
            productId, "", "", "", "", 0, false
        );


        orders[orderId] = Order({
            id: orderId,
            productId: productId,
            buyer: msg.sender,
            seller: prod.owner,
            value: msg.value,
            status: OrderStatus.Created,
            timestamp: block.timestamp
        });


        emit OrderPlaced(orderId, productId, msg.sender, prod.owner, msg.value);
    }


    /// @notice Buyer confirms delivery; funds are released to seller, product ownership transferred
    function confirmDelivery(uint256 orderId) external {
        Order storage od = orders[orderId];
        require(od.status == OrderStatus.Created, "Cannot confirm");
        require(msg.sender == od.buyer, "Not buyer");


        od.status = OrderStatus.Delivered;
        od.timestamp = block.timestamp;


        // Transfer product ownership to buyer
        productRegistry.transferProductOwnership(od.productId, od.buyer);


        // Release funds to seller
        payoutToSeller(orderId);


        emit DeliveryConfirmed(orderId, od.buyer);
        emit OrderCompleted(orderId);
    }


    /// @notice Buyer or seller can open a dispute (pauses fund release)
    function openDispute(uint256 orderId) external {
        Order storage od = orders[orderId];
        require(od.status == OrderStatus.Created, "Order not active");
        require(msg.sender == od.buyer || msg.sender == od.seller, "Not party");
        od.status = OrderStatus.Disputed;
        od.timestamp = block.timestamp;
        emit DisputeOpened(orderId, msg.sender);
    }


    /// @notice Admin resolves dispute: refund to buyer or release to seller
    /// @dev In a real-world system, use access control; here, anyone can call for demo/testing
    function resolveDispute(
        uint256 orderId,
        bool refundBuyer // true = refund, false = pay seller
    ) external {
        Order storage od = orders[orderId];
        require(od.status == OrderStatus.Disputed, "Order not disputed");
        require(od.value > 0, "No funds");


        od.timestamp = block.timestamp;
        if (refundBuyer) {
            od.status = OrderStatus.Refunded;
            (bool sent, ) = payable(od.buyer).call{value: od.value}("");
            require(sent, "Refund failed");
            emit Refunded(orderId, od.buyer, od.value);
        } else {
            od.status = OrderStatus.Completed;
            payoutToSeller(orderId);
            emit Released(orderId, od.seller, od.value);
            // Optionally, transfer ownership if successful for seller
            productRegistry.transferProductOwnership(od.productId, od.buyer); // If buyer won, skip this if refund
            emit OrderCompleted(orderId);
        }
    }


    /// @notice Internal utility: Pay seller and mark order as completed
    function payoutToSeller(uint256 orderId) internal {
        Order storage od = orders[orderId];
        require(od.status == OrderStatus.Delivered || od.status == OrderStatus.Completed, "Not eligible for payout");
        require(od.value > 0, "No value to transfer");


        uint256 amount = od.value;
        od.value = 0; // Prevent reentrancy
        (bool sent, ) = payable(od.seller).call{value: amount}("");
        require(sent, "Payout failed");
        od.status = OrderStatus.Completed;
    }


    // --- View Helpers ---


    function getOrder(uint256 orderId) external view returns (Order memory) {
        return orders[orderId];
    }


    // For UI: get all orderIds for a buyer (inefficient on-chain; index off-chain in prod)
    function getOrdersByBuyer(address buyer) external view returns (uint256[] memory ids) {
        uint256 count = 0;
        for (uint256 i = 1; i <= orderCount; i++) {
            if (orders[i].buyer == buyer) count++;
        }
        ids = new uint256[](count);
        uint256 pos = 0;
        for (uint256 i = 1; i <= orderCount; i++) {
            if (orders[i].buyer == buyer) {
                ids[pos] = i;
                pos++;
            }
        }
        return ids;
    }


    /// @notice Check if buyer has completed purchase for productId
    /// @param buyer The buyer address
    /// @param productId The product id
    /// @return bool true if buyer has a Completed (status==4) order for product
    function hasPurchased(address buyer, uint256 productId) external view returns (bool) {
        for (uint256 i = 1; i <= orderCount; i++) {
            Order memory od = orders[i];
            if (
                od.buyer == buyer &&
                od.productId == productId &&
                od.status == OrderStatus.Completed
            ) {
                return true;
            }
        }
        return false;
    }
}
