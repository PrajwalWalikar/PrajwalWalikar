import requests
import concurrent.futures
import time
import argparse

parser = argparse.ArgumentParser(description="Python Load Tester")
parser.add_argument('--url', type=str, required=True, help="Target URL")
parser.add_argument('--concurrency', type=int, default=10, help="Number of concurrent workers")
parser.add_argument('--requests', type=int, default=100, help="Total number of requests to send")
args = parser.parse_args()

def send_request(session, url):
    start = time.time()
    try:
        response = session.get(url)
        latency = time.time() - start
        return (response.status_code, latency)
    except Exception as e:
        return (None, None)

def main():
    results = []
    with requests.Session() as session:
        with concurrent.futures.ThreadPoolExecutor(max_workers=args.concurrency) as executor:
            futures = [executor.submit(send_request, session, args.url) for _ in range(args.requests)]
            for future in concurrent.futures.as_completed(futures):
                status, latency = future.result()
                if status:
                    print(f"Status: {status}, Response Time: {latency:.3f}s")
                    results.append(latency)
                else:
                    print("Request failed")

    if results:
        print("\n=== Load Test Summary ===")
        print(f"Total Requests: {len(results)}")
        print(f"Average Response Time: {sum(results)/len(results):.3f}s")
        print(f"Max Response Time: {max(results):.3f}s")
        print(f"Min Response Time: {min(results):.3f}s")

if __name__ == "__main__":
    main()

