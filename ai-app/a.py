from langchain_core.messages import HumanMessage, SystemMessage
from langchain_core.output_parsers import StrOutputParser

x = HumanMessage(content="Hello, world!")
y = SystemMessage(content="You are a helpful assistant.")

parser = StrOutputParser()

chain = x | y | parser

print(chain.invoke("Hello, world!"))
