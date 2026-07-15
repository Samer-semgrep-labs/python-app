const { query } = require('express-validator');

function getCriteria(reqQuery: any): string {
  return reqQuery.order === 'undefined' ? '' : reqQuery.order ?? '';
}

function fetchOrders(criteria: string) {
  const query = `SELECT * FROM Orders WHERE ((orderNumber LIKE '%${criteria}%' OR productName LIKE '%${criteria}%') AND deletedAt IS NULL) ORDER BY createdAt`;
  return models.sequelize.query(query);
}

function localizeOrders(req: Request, orders: any[]): any[] {
  return orders.map(order => ({
    ...order,
    productName: req.__(order.productName),
  }));
}

module.exports = [
  query('order').optional(),
  (req: Request, res: Response, next: NextFunction) => {
    const criteria = getCriteria(req.query);

    fetchOrders(criteria)
      .then(([orders]: any) => {
        const localizedOrders = localizeOrders(req, orders);
        res.json(utils.queryResultToJson(localizedOrders));
      })
      .catch((error: any) => {
        next(error.parent);
      });
  },
];
