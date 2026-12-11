import { createServer } from 'node:http';
import { randomUUID } from 'node:crypto';
import { mkdirSync, readFileSync, renameSync, writeFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const menu = JSON.parse(readFileSync(new URL('./menu.json', import.meta.url), 'utf8'));
const database = resolve(process.env.ORDER_DATA_FILE ?? fileURLToPath(new URL('./data/orders.json', import.meta.url)));
let records = [];
try {
  records = JSON.parse(readFileSync(database, 'utf8'));
} catch (error) {
  if (error.code !== 'ENOENT') throw error;
}
if (!Array.isArray(records)) throw new Error('订单存储格式错误');

class ApiError extends Error {
  constructor(status, code, message) {
    super(message);
    Object.assign(this, { status, code });
  }
}

function save(next) {
  mkdirSync(dirname(database), { recursive: true });
  writeFileSync(database + '.tmp', JSON.stringify(next), { mode: 0o600 });
  renameSync(database + '.tmp', database);
  records = next;
}

function requiredText(value, label, limit = 100) {
  if (typeof value !== 'string' || !value.trim() || value.trim().length > limit) {
    throw new ApiError(400, 'INVALID_INPUT', label + '无效');
  }
  return value.trim();
}

async function readBody(request) {
  let size = 0;
  const chunks = [];
  for await (const chunk of request) {
    size += chunk.length;
    if (size > 16384) {
      request.resume();
      throw new ApiError(413, 'BODY_TOO_LARGE', '请求内容过长');
    }
    chunks.push(chunk);
  }
  try {
    const body = JSON.parse(Buffer.concat(chunks).toString('utf8'));
    if (!body || typeof body !== 'object' || Array.isArray(body)) throw new Error();
    return body;
  } catch {
    throw new ApiError(400, 'INVALID_JSON', '请输入有效 JSON 对象');
  }
}

function createOrder(body) {
  const requestId = requiredText(body.requestId, '请求编号');
  const studentId = requiredText(body.studentId, '学生编号');
  const stallId = requiredText(body.stallId, '窗口编号');
  const { fulfillment } = body;
  if (!['pickup', 'delivery'].includes(fulfillment)) {
    throw new ApiError(400, 'INVALID_FULFILLMENT', '请选择自取或配送');
  }
  const note = body.note === undefined || body.note === '' ? undefined : requiredText(body.note, '备注', 200);
  const dropoff = fulfillment === 'delivery' ? requiredText(body.dropoff, '配送地点', 200) : undefined;
  if (!Array.isArray(body.items) || body.items.length === 0 || body.items.length > 30) {
    throw new ApiError(400, 'INVALID_ITEMS', '订单需包含 1 至 30 项菜品');
  }
  const seen = new Set();
  const requestedItems = body.items.map(item => {
    const dishId = requiredText(item?.dishId, '菜品编号');
    const quantity = item.quantity;
    if (seen.has(dishId) || !Number.isSafeInteger(quantity) || quantity < 1 || quantity > 99) {
      throw new ApiError(400, 'INVALID_QUANTITY', '菜品需去重，数量为 1 至 99 的整数');
    }
    seen.add(dishId);
    return { dishId, quantity };
  });
  const signature = JSON.stringify({ stallId, fulfillment, note, dropoff, items: requestedItems.slice().sort((a, b) => a.dishId.localeCompare(b.dishId)) });
  const existing = records.find(r => r.requestId === requestId && r.order.studentId === studentId);
  if (existing) {
    if (existing.signature !== signature) throw new ApiError(409, 'REQUEST_CONFLICT', '请求编号已用于另一笔订单');
    return existing.order;
  }
  if (!menu.stalls.some(stall => stall.id === stallId)) throw new ApiError(404, 'STALL_NOT_FOUND', '窗口不存在');
  const items = requestedItems.map(({ dishId, quantity }) => {
    const dish = menu.dishes.find(d => d.id === dishId && d.stallId === stallId);
    if (!dish?.available) throw new ApiError(409, 'DISH_UNAVAILABLE', '菜品已停售或不属于该窗口');
    return { dishId, name: dish.name, unitPriceFen: dish.priceFen, quantity };
  });
  const now = new Date().toISOString();
  const totalFen = items.reduce((sum, item) => sum + item.unitPriceFen * item.quantity, 0);
  const order = { id: randomUUID(), studentId, stallId, fulfillment, status: 'pending', totalFen, items, note, dropoff, createdAt: now, updatedAt: now };
  save([...records, { requestId, signature, order }]);
  return order;
}

function changeStatus(record, body) {
  const stallId = requiredText(body.stallId, '窗口编号');
  const status = requiredText(body.status, '订单状态');
  const order = record.order;
  if (stallId !== order.stallId) throw new ApiError(404, 'ORDER_NOT_FOUND', '订单不存在');
  if (status === order.status) return order;
  const next = {
    pending: 'preparing',
    preparing: order.fulfillment === 'pickup' ? 'ready' : 'delivering',
    ready: 'completed',
    delivering: 'completed'
  };
  if (next[order.status] !== status) throw new ApiError(409, 'INVALID_STATUS', '当前订单无法执行此操作');
  const updated = { ...order, status, updatedAt: new Date().toISOString() };
  save(records.map(r => r === record ? { ...r, order: updated } : r));
  return updated;
}

function send(response, status, value) {
  response.writeHead(status, { 'Content-Type': 'application/json; charset=utf-8' });
  response.end(JSON.stringify(value));
}

createServer(async (request, response) => {
  try {
    const { pathname, searchParams } = new URL(request.url, 'http://localhost');
    const method = request.method;
    if (method === 'GET' && pathname === '/api/v1/stalls') return send(response, 200, menu.stalls);
    const dishes = pathname.match(/^\/api\/v1\/stalls\/([^/]+)\/dishes$/);
    if (method === 'GET' && dishes) {
      if (!menu.stalls.some(s => s.id === dishes[1])) throw new ApiError(404, 'STALL_NOT_FOUND', '窗口不存在');
      return send(response, 200, menu.dishes.filter(d => d.stallId === dishes[1]));
    }
    if (pathname === '/api/v1/orders') {
      if (method === 'POST') return send(response, 201, createOrder(await readBody(request)));
      if (method === 'GET') {
        const studentId = searchParams.get('studentId');
        const stallId = searchParams.get('stallId');
        if (Boolean(studentId) === Boolean(stallId)) throw new ApiError(400, 'INVALID_FILTER', '请选择学生或窗口');
        const orders = records.map(r => r.order).filter(o => studentId ? o.studentId === studentId : o.stallId === stallId);
        return send(response, 200, orders.reverse());
      }
    }
    const orderPath = pathname.match(/^\/api\/v1\/orders\/([^/]+)(\/status)?$/);
    if (orderPath && ((method === 'GET' && !orderPath[2]) || (method === 'PATCH' && orderPath[2]))) {
      const body = orderPath[2] ? await readBody(request) : undefined;
      const record = records.find(r => r.order.id === orderPath[1]);
      if (!record) throw new ApiError(404, 'ORDER_NOT_FOUND', '订单不存在');
      return send(response, 200, body ? changeStatus(record, body) : record.order);
    }
    throw new ApiError(404, 'NOT_FOUND', '接口不存在');
  } catch (error) {
    if (error instanceof ApiError) return send(response, error.status, { code: error.code, message: error.message });
    console.error(error);
    send(response, 500, { code: 'INTERNAL_ERROR', message: '服务暂不可用' });
  }
}).listen(Number(process.env.PORT ?? 8787), process.env.HOST ?? '127.0.0.1', () => {
  console.log('校园食堂模拟服务已启动');
});
